"""Secure password recovery operations."""

import hashlib
import hmac

from datetime import timedelta
from uuid import uuid4

from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.account_policy import can_reset_password
from app.core.security import hash_password, verify_password

from app.core.email import EmailService, EmailDeliveryError

from app.core.otp import (
    generate_otp,
    hash_otp,
    verify_otp,
    OTP_EXPIRATION_MINUTES,
    OTP_MAX_ATTEMPTS,
)

from app.repositories.auth_challenge_repository import (
    AuthChallengeRepository,
)

from app.repositories.auth_security_event_repository import (
    AuthSecurityEventRepository,
)

from app.services.auth_rate_limit_service import (
    AuthRateLimitService,
)


class PasswordResetService:

    PURPOSE = "password_reset"

    def __init__(self, db: Session, email_service=None):

        self.db = db
        self.challenges = AuthChallengeRepository(db)
        self.events = AuthSecurityEventRepository(db)
        self.limiter = AuthRateLimitService(db)
        self.mail = email_service or EmailService()

    def _secret(self):

        return settings.OTP_SECRET_KEY.get_secret_value()

    def _identifier(self, email):

        return hmac.new(
            self._secret().encode("utf-8"),
            f"identifier:email:{email}".encode("utf-8"),
            hashlib.sha256,
        ).hexdigest()

    def _get_user(self, email):

        return self.db.execute(
            text("""
                SELECT *
                FROM public.users
                WHERE lower(email) = :email
                FOR UPDATE
            """),
            {"email": email},
        ).mappings().one_or_none()

    def _eligible(self, user):

        return (
            user is not None
            and user["password_hash"] is not None
            and can_reset_password(
                user["status"],
                user["email_verified_at"],
                user["deleted_at"],
            )
        )

    def _allow(
        self,
        event,
        identifier,
        ip,
        limit,
    ):

        if not self.limiter.allow_ip(event, ip):
            return False

        self.db.execute(
            text("""
                SELECT pg_advisory_xact_lock(
                    hashtextextended(:key, 0)
                )
            """),
            {"key": f"{event}:{identifier}"},
        )

        count = self.events.count_recent_events(
            event_type=event,
            identifier_hash=identifier,
            window_seconds=600,
        )

        return count < limit

    def _revoke_sessions(self, user_id):

        self.db.execute(
            text("""
                UPDATE public.users
                SET session_version = session_version + 1
                WHERE id = :user_id
            """),
            {"user_id": user_id},
        )

        self.db.execute(
            text("""
                UPDATE public.refresh_tokens
                SET revoked_at = clock_timestamp()
                WHERE user_id = :user_id
                  AND revoked_at IS NULL
            """),
            {"user_id": user_id},
        )

    def request_reset(self, email, ip, user_agent=None):

        email = email.strip().lower()

        identifier = self._identifier(email)

        challenge_id = None
        otp = None
        recipient = None

        try:

            if not self._allow(
                "password_reset_request",
                identifier,
                ip,
                3,
            ):

                self.db.rollback()
                return

            user = self._get_user(email)

            self.events.create(
                event_type="password_reset_request",
                outcome="success",
                user_id=user["id"] if user else None,
                identifier_hash=identifier,
                ip_address=ip,
                user_agent=user_agent,
            )

            if self._eligible(user):

                user_id = user["id"]

                self.challenges.revoke_open_challenges(
                    user_id,
                    self.PURPOSE,
                )

                now = self.db.execute(
                    text("SELECT clock_timestamp()")
                ).scalar_one()

                challenge_id = uuid4()
                otp = generate_otp()
                recipient = user["email"]

                self.challenges.create(
                    challenge_id=challenge_id,
                    user_id=user_id,
                    purpose=self.PURPOSE,
                    secret_hash=hash_otp(
                        otp,
                        challenge_id,
                        self.PURPOSE,
                        self._secret(),
                    ),
                    expires_at=now + timedelta(
                        minutes=OTP_EXPIRATION_MINUTES
                    ),
                    max_attempts=OTP_MAX_ATTEMPTS,
                )

            self.db.commit()

        except Exception:

            self.db.rollback()
            raise

        if challenge_id is not None:

            try:

                self.mail.send_password_reset_email(
                    recipient,
                    otp,
                )

            except EmailDeliveryError:

                try:

                    self.db.execute(
                        text("""
                            UPDATE public.auth_challenges
                            SET revoked_at = clock_timestamp()
                            WHERE id = :id
                              AND consumed_at IS NULL
                              AND revoked_at IS NULL
                        """),
                        {"id": challenge_id},
                    )

                    self.db.commit()

                except Exception:

                    self.db.rollback()
                    raise

                raise

    def reset_password(
        self,
        email,
        otp,
        new_password,
        ip,
        user_agent=None,
    ):

        email = email.strip().lower()
        identifier = self._identifier(email)

        if not 15 <= len(new_password) <= 128:
            raise ValueError("Invalid password length.")

        success = False

        try:

            if not self._allow(
                "password_reset",
                identifier,
                ip,
                10,
            ):

                self.db.rollback()
                return False

            user = self._get_user(email)

            if self._eligible(user):

                challenge = self.challenges.get_open_challenge(
                    user["id"],
                    self.PURPOSE,
                )

                if challenge is not None:

                    now = self.db.execute(
                        text("SELECT clock_timestamp()")
                    ).scalar_one()

                    valid = (
                        challenge["expires_at"] > now
                        and challenge["failed_attempts"]
                            < challenge["max_attempts"]
                    )

                    if valid:

                        correct = verify_otp(
                            otp,
                            challenge["id"],
                            self.PURPOSE,
                            self._secret(),
                            challenge["secret_hash"],
                        )

                        if correct:

                            new_hash = hash_password(
                                new_password
                            )

                            success = self.challenges.consume(
                                challenge["id"]
                            )

                            if success:

                                self.db.execute(
                                    text("""
                                        UPDATE public.users
                                        SET password_hash = :hash
                                        WHERE id = :id
                                    """),
                                    {
                                        "hash": new_hash,
                                        "id": user["id"],
                                    },
                                )

                                self._revoke_sessions(
                                    user["id"]
                                )

                        else:

                            self.challenges.increment_failed_attempts(
                                challenge["id"]
                            )

            self.events.create(
                event_type="password_reset",
                outcome="success" if success else "failure",
                user_id=user["id"] if user else None,
                identifier_hash=identifier,
                ip_address=ip,
                user_agent=user_agent,
            )

            self.db.commit()

            return success

        except Exception:

            self.db.rollback()
            raise


    def change_password(
        self,
        user_id,
        current_password,
        new_password,
        ip,
        user_agent=None,
    ):

        if not 15 <= len(new_password) <= 128:
            raise ValueError("Invalid password length.")

        try:

            if not self.limiter.allow_ip(
                "password_change",
                ip,
            ):
                self.db.rollback()
                return False

            user = self.db.execute(
                text("""
                    SELECT *
                    FROM public.users
                    WHERE id = :id
                    FOR UPDATE
                """),
                {"id": user_id},
            ).mappings().one_or_none()

            identifier = (
                self._identifier(user["email"])
                if user else None
            )

            if identifier:

                recent = self.events.count_recent_events(
                    event_type="password_change",
                    identifier_hash=identifier,
                    window_seconds=600,
                )

                if recent >= 5:
                    self.db.rollback()
                    return False

            success = (
                self._eligible(user)
                and verify_password(
                    current_password,
                    user["password_hash"],
                )
                and current_password != new_password
            )

            if success:

                self.db.execute(
                    text("""
                        UPDATE public.users
                        SET password_hash = :hash
                        WHERE id = :id
                    """),
                    {
                        "hash": hash_password(new_password),
                        "id": user_id,
                    },
                )

                self.challenges.revoke_open_challenges(
                    user_id,
                    self.PURPOSE,
                )

                self._revoke_sessions(user_id)

            self.events.create(
                event_type="password_change",
                outcome="success" if success else "failure",
                user_id=user_id if user else None,
                identifier_hash=identifier,
                ip_address=ip,
                user_agent=user_agent,
            )

            self.db.commit()

            return bool(success)

        except Exception:

            self.db.rollback()
            raise
