"""Email verification business logic."""

from ipaddress import ip_address
import hashlib
import hmac
from datetime import timedelta
from uuid import UUID, uuid4

from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.account_policy import can_verify_email
from app.services.auth_rate_limit_service import (
    AuthRateLimitService,
)

from app.core.otp import (
    generate_otp,
    hash_otp,
    verify_otp,
    OTP_EXPIRATION_MINUTES,
    OTP_MAX_ATTEMPTS,
)

from app.core.email import EmailService

from app.repositories.auth_challenge_repository import (
    AuthChallengeRepository,
)

from app.repositories.auth_security_event_repository import (
    AuthSecurityEventRepository,
)


class EmailVerificationService:

    PURPOSE = "email_verification"

    def __init__(
        self,
        db: Session,
        email_service: EmailService | None = None,
    ):

        self.db = db

        self.challenges = AuthChallengeRepository(db)

        self.events = AuthSecurityEventRepository(db)

        self.rate_limits = AuthRateLimitService(db)

        self.email_service = (
            email_service or EmailService()
        )

    def _identifier_hash(self, email: str) -> str:

        return hmac.new(
            settings.OTP_SECRET_KEY.get_secret_value().encode("utf-8"),
            f"identifier:email:{email.strip().lower()}".encode("utf-8"),
            hashlib.sha256,
        ).hexdigest()

    def _get_user(self, email: str):

        result = self.db.execute(
            text("""
                SELECT
                    id,
                    email,
                    status,
                    email_verified_at,
                    deleted_at

                FROM public.users

                WHERE lower(email) = :email

                FOR UPDATE
            """),
            {"email": email.strip().lower()},
        )

        return result.mappings().one_or_none()

    def request_verification(
        self,
        email: str,
        ip_address: str | None = None,
        user_agent: str | None = None,
    ) -> None:

        email = email.strip().lower()

        identifier = self._identifier_hash(email)

        challenge_id = None
        otp = None
        recipient = None

        try:

            if ip_address is not None:

                if not self.rate_limits.allow_ip(
                    "otp_request",
                    ip_address,
                ):
                    self.db.rollback()
                    return

            # Serialize requests for the same email.

            self.db.execute(
                text("""
                    SELECT pg_advisory_xact_lock(
                        hashtextextended(:identifier, 0)
                    )
                """),
                {"identifier": f"otp-request:{identifier}"},
            )

            recent_requests = self.events.count_recent_events(
                event_type="otp_request",
                identifier_hash=identifier,
                window_seconds=600,
            )

            if recent_requests >= 3:

                self.db.rollback()
                return

            user = self._get_user(email)

            eligible = (
                user is not None
                and can_verify_email(
                    status=user["status"],
                    email_verified_at=user["email_verified_at"],
                    deleted_at=user["deleted_at"],
                )
            )

            self.events.create(
                event_type="otp_request",
                outcome="success",
                user_id=user["id"] if user else None,
                identifier_hash=identifier,
                ip_address=ip_address,
                user_agent=user_agent,
            )

            if eligible:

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

                secret_hash = hash_otp(
                    otp,
                    challenge_id,
                    self.PURPOSE,
                    settings.OTP_SECRET_KEY.get_secret_value(),
                )

                self.challenges.create(
                    challenge_id=challenge_id,
                    user_id=user_id,
                    purpose=self.PURPOSE,
                    secret_hash=secret_hash,
                    expires_at=now + timedelta(
                        minutes=OTP_EXPIRATION_MINUTES
                    ),
                    max_attempts=OTP_MAX_ATTEMPTS,
                )

                recipient = user["email"]

            self.db.commit()

        except Exception:

            self.db.rollback()
            raise

        # Send only after the database transaction commits.

        if challenge_id is not None:

            try:

                self.email_service.send_verification_email(
                    recipient,
                    otp,
                )

            except Exception:

                self.db.rollback()

                try:

                    self.db.execute(
                        text("""
                            UPDATE public.auth_challenges
                            SET revoked_at = clock_timestamp()

                            WHERE id = :challenge_id
                              AND consumed_at IS NULL
                              AND revoked_at IS NULL
                        """),
                        {"challenge_id": challenge_id},
                    )

                    self.db.commit()

                except Exception:

                    self.db.rollback()
                    raise

                raise

    def verify_email(
        self,
        email: str,
        otp: str,
        ip_address: str | None = None,
        user_agent: str | None = None,
    ) -> bool:

        email = email.strip().lower()

        identifier = self._identifier_hash(email)

        verified = False
        user_id = None

        try:

            if ip_address is not None:

                if not self.rate_limits.allow_ip(
                    "otp_verification",
                    ip_address,
                ):
                    self.db.rollback()
                    return False

            self.db.execute(
                text("""
                    SELECT pg_advisory_xact_lock(
                        hashtextextended(:identifier, 0)
                    )
                """),
                {"identifier": f"otp-verify:{identifier}"},
            )

            recent_attempts = self.events.count_recent_events(
                event_type="otp_verification",
                identifier_hash=identifier,
                window_seconds=600,
            )

            if recent_attempts >= 10:

                self.db.rollback()
                return False

            user = self._get_user(email)

            if user is not None:

                user_id = user["id"]

                eligible = can_verify_email(
                    status=user["status"],
                    email_verified_at=user["email_verified_at"],
                    deleted_at=user["deleted_at"],
                )

                if eligible:

                    challenge = (
                        self.challenges.get_open_challenge(
                            user_id,
                            self.PURPOSE,
                        )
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
                                settings.OTP_SECRET_KEY.get_secret_value(),
                                challenge["secret_hash"],
                            )

                            if correct:

                                verified = self.challenges.consume(
                                    challenge["id"]
                                )

                                if verified:

                                    self.db.execute(
                                        text("""
                                            UPDATE public.users

                                            SET
                                                email_verified_at =
                                                    clock_timestamp(),

                                                status = 'active'

                                            WHERE id = :user_id
                                        """),
                                        {"user_id": user_id},
                                    )

                            else:

                                self.challenges.increment_failed_attempts(
                                    challenge["id"]
                                )

            self.events.create(
                event_type="otp_verification",
                outcome="success" if verified else "failure",
                user_id=user_id,
                identifier_hash=identifier,
                ip_address=ip_address,
                user_agent=user_agent,
            )

            self.db.commit()

            return verified

        except Exception:

            self.db.rollback()
            raise
