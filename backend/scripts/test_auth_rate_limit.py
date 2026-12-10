from uuid import uuid4
from secrets import token_hex
from unittest.mock import Mock

from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.email import EmailService

from app.services.auth_rate_limit_service import (
    AuthRateLimitService,
)

from app.services.email_verification_service import (
    EmailVerificationService,
)


engine = create_engine(
    settings.DATABASE_URL.set(
        database="bosla_migration_final_test"
    ),
    hide_parameters=True,
)


def random_ip():

    return "2001:db8:" + ":".join(
        token_hex(2) for _ in range(6)
    )


def run_tests():

    with Session(engine) as db:

        assert db.execute(
            text("SELECT current_database()")
        ).scalar_one() == "bosla_migration_final_test"

        assert db.execute(
            text("SELECT current_user")
        ).scalar_one() == "bosla_backend"

        db.rollback()

        print("[PASS] Test database and role verified.")

        mail = Mock(spec=EmailService)

        service = EmailVerificationService(
            db,
            email_service=mail,
        )

        limiter = AuthRateLimitService(db)

        ip = random_ip()

        assert not limiter.allow_ip(
            "otp_request",
            "invalid-ip",
        )

        assert not limiter.allow_ip(
            "otp_request",
            None,
        )

        print("[PASS] Invalid client addresses rejected.")

        for _ in range(20):

            service.request_verification(
                email=f"{uuid4()}@example.com",
                ip_address=ip,
            )

        assert limiter.events.count_recent_ip_events(
            event_type="otp_request",
            ip_address=ip,
            window_seconds=600,
        ) == 20

        db.rollback()

        print("[PASS] IP request events tracked.")

        service.request_verification(
            email=f"{uuid4()}@example.com",
            ip_address=ip,
        )

        assert limiter.events.count_recent_ip_events(
            event_type="otp_request",
            ip_address=ip,
            window_seconds=600,
        ) == 20

        db.rollback()

        print("[PASS] IP request limit enforced.")

        other_ip = random_ip()

        service.request_verification(
            email=f"{uuid4()}@example.com",
            ip_address=other_ip,
        )

        assert limiter.events.count_recent_ip_events(
            event_type="otp_request",
            ip_address=other_ip,
            window_seconds=600,
        ) == 1

        db.rollback()

        print("[PASS] IP isolation verified.")

        for _ in range(50):

            assert not service.verify_email(
                email=f"{uuid4()}@example.com",
                otp="123456",
                ip_address=ip,
            )

        assert limiter.events.count_recent_ip_events(
            event_type="otp_verification",
            ip_address=ip,
            window_seconds=600,
        ) == 50

        db.rollback()

        print("[PASS] IP verification events tracked.")

        assert not service.verify_email(
            email=f"{uuid4()}@example.com",
            otp="123456",
            ip_address=ip,
        )

        assert limiter.events.count_recent_ip_events(
            event_type="otp_verification",
            ip_address=ip,
            window_seconds=600,
        ) == 50

        db.rollback()

        print("[PASS] IP verification limit enforced.")

        mail.send_verification_email.assert_not_called()

        print("[PASS] No real emails sent.")

        print("[PASS] All 8 rate limit checks completed.")


if __name__ == "__main__":

    try:
        run_tests()
    finally:
        engine.dispose()
