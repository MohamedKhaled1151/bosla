"""Account lifecycle and global session management."""

from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.account_policy import can_access_account
from app.core.security import verify_password

from app.repositories.auth_challenge_repository import (
    AuthChallengeRepository,
)

from app.repositories.auth_security_event_repository import (
    AuthSecurityEventRepository,
)


class AccountManagementService:

    def __init__(self, db: Session):

        self.db = db
        self.events = AuthSecurityEventRepository(db)
        self.challenges = AuthChallengeRepository(db)

    def execute(
        self,
        user_id,
        session_version,
        action,
        password=None,
    ):

        if action not in (
            "logout_all",
            "deactivate",
            "delete",
        ):
            raise ValueError("Unsupported account action.")

        event_type = {
            "logout_all": "logout",
            "deactivate": "account_suspended",
            "delete": "account_deleted",
        }[action]

        try:

            user = self.db.execute(
                text("""
                    SELECT *
                    FROM public.users
                    WHERE id = :id
                    FOR UPDATE
                """),
                {"id": user_id},
            ).mappings().one_or_none()

            if (
                user is None
                or not can_access_account(
                    user["status"],
                    user["email_verified_at"],
                    user["deleted_at"],
                )
                or user["session_version"] != session_version
            ):

                self.db.rollback()
                return False

            if action != "logout_all":

                recent_attempts = self.db.execute(
                    text("""
                        SELECT COUNT(*)
                        FROM public.auth_security_events
                        WHERE user_id = :id
                          AND event_type IN (
                              'account_suspended',
                              'account_deleted'
                          )
                          AND outcome = 'failure'
                          AND created_at >= (
                              clock_timestamp()
                              - INTERVAL '10 minutes'
                          )
                    """),
                    {"id": user_id},
                ).scalar_one()

                if recent_attempts >= 5:
                    self.db.rollback()
                    return False

                if (
                    not user["password_hash"]
                    or not password
                    or not verify_password(
                        password,
                        user["password_hash"],
                    )
                ):

                    self.events.create(
                        event_type=event_type,
                        outcome="failure",
                        user_id=user_id,
                    )

                    self.db.commit()

                    return False

            self.db.execute(
                text("""
                    UPDATE public.users
                    SET session_version = session_version + 1
                    WHERE id = :id
                """),
                {"id": user_id},
            )

            self.db.execute(
                text("""
                    UPDATE public.refresh_tokens
                    SET revoked_at = clock_timestamp()
                    WHERE user_id = :id
                      AND revoked_at IS NULL
                """),
                {"id": user_id},
            )

            if action == "deactivate":

                self.db.execute(
                    text("""
                        UPDATE public.users
                        SET status = 'suspended'
                        WHERE id = :id
                    """),
                    {"id": user_id},
                )

            elif action == "delete":

                self.db.execute(
                    text("""
                        UPDATE public.users
                        SET status = 'deleted',
                            deleted_at = clock_timestamp(),
                            password_hash = NULL
                        WHERE id = :id
                    """),
                    {"id": user_id},
                )

            if action != "logout_all":

                for purpose in (
                    "email_verification",
                    "password_reset",
                ):

                    self.challenges.revoke_open_challenges(
                        user_id,
                        purpose,
                    )

            self.events.create(
                event_type=event_type,
                outcome="success",
                user_id=user_id,
            )

            self.db.commit()

            return True

        except Exception:

            self.db.rollback()
            raise
