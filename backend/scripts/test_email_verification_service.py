from uuid import uuid4
from unittest.mock import Mock

from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.email import EmailService, EmailDeliveryError
from app.services.email_verification_service import (
    EmailVerificationService,
)


engine = create_engine(
    settings.DATABASE_URL.set(
        database="bosla_migration_final_test"
    ),
    hide_parameters=True,
)

TEST_PREFIX = f"verification-test-{uuid4()}"


def create_user(db):

    email = f"{TEST_PREFIX}-{uuid4()}@example.com"

    user_id = db.execute(
        text("""
            INSERT INTO public.users (
                email,
                status
            )
            VALUES (
                :email,
                'pending'
            )
            RETURNING id
        """),
        {"email": email},
    ).scalar_one()

    db.commit()

    return user_id, email


def get_challenge(db, user_id):

    result = db.execute(
        text("""
            SELECT *
            FROM public.auth_challenges
            WHERE user_id = :user_id
              AND consumed_at IS NULL
              AND revoked_at IS NULL
        """),
        {"user_id": user_id},
    ).mappings().one_or_none()

    db.rollback()

    return result


def run_tests():

    with Session(engine) as db:

        database = db.execute(
            text("SELECT current_database()")
        ).scalar_one()

        role = db.execute(
            text("SELECT current_user")
        ).scalar_one()

        assert database == "bosla_migration_final_test"
        assert role == "bosla_backend"

        db.rollback()

        print("[PASS] Test database and role verified.")

        mail = Mock(spec=EmailService)

        service = EmailVerificationService(
            db,
            email_service=mail,
        )

        # TEST 02: Request verification

        user_id, email = create_user(db)

        service.request_verification(email)

        mail.send_verification_email.assert_called_once()

        recipient, otp = (
            mail.send_verification_email.call_args.args
        )

        assert recipient == email
        assert len(otp) == 6

        print("[PASS] Verification email requested.")

        # TEST 03: Protected OTP storage

        challenge = get_challenge(db, user_id)

        assert challenge is not None
        assert challenge["secret_hash"] != otp

        print("[PASS] Protected OTP storage verified.")

        # TEST 04: Incorrect OTP

        wrong_otp = (
            "000000" if otp != "000000" else "111111"
        )

        assert not service.verify_email(email, wrong_otp)

        challenge = get_challenge(db, user_id)

        assert challenge["failed_attempts"] == 1

        print("[PASS] Incorrect OTP rejected.")

        # TEST 05: Correct OTP

        assert service.verify_email(email, otp)

        print("[PASS] Correct OTP accepted.")

        # TEST 06: Account activation

        user = db.execute(
            text("""
                SELECT status, email_verified_at
                FROM public.users
                WHERE id = :user_id
            """),
            {"user_id": user_id},
        ).mappings().one()

        assert user["status"] == "active"
        assert user["email_verified_at"] is not None

        db.rollback()

        print("[PASS] Account activated successfully.")

        # TEST 07: OTP reuse

        assert not service.verify_email(email, otp)

        print("[PASS] OTP reuse blocked.")

        # TEST 08: Verified account

        mail.reset_mock()

        service.request_verification(email)

        mail.send_verification_email.assert_not_called()

        print("[PASS] Verified account resend blocked.")

        # TEST 09: Unknown account

        service.request_verification(
            f"{TEST_PREFIX}-unknown@example.com"
        )

        mail.send_verification_email.assert_not_called()

        print("[PASS] Unknown account handled.")

        # TEST 10: Maximum failed attempts

        user_id, email = create_user(db)

        service.request_verification(email)

        otp = mail.send_verification_email.call_args.args[1]

        wrong_otp = (
            "000000" if otp != "000000" else "111111"
        )

        for _ in range(5):

            assert not service.verify_email(
                email,
                wrong_otp,
            )

        assert get_challenge(db, user_id) is None
        assert not service.verify_email(email, otp)

        print("[PASS] Maximum OTP attempts enforced.")

        # TEST 11: Resend replaces old challenge

        user_id, email = create_user(db)

        service.request_verification(email)

        old_id = get_challenge(db, user_id)["id"]

        service.request_verification(email)

        new_id = get_challenge(db, user_id)["id"]

        assert old_id != new_id

        old_challenge = db.execute(
            text("""
                SELECT revoked_at
                FROM public.auth_challenges
                WHERE id = :id
            """),
            {"id": old_id},
        ).scalar_one()

        assert old_challenge is not None

        db.rollback()

        print("[PASS] Old challenge revoked on resend.")

        # TEST 12: OTP request rate limit

        service.request_verification(email)

        mail.reset_mock()

        service.request_verification(email)

        mail.send_verification_email.assert_not_called()

        print("[PASS] OTP request rate limit enforced.")

        # TEST 13: Expired OTP

        user_id, email = create_user(db)

        service.request_verification(email)

        otp = mail.send_verification_email.call_args.args[1]

        db.execute(
            text("""
                UPDATE public.auth_challenges
                SET created_at = clock_timestamp()
                        - INTERVAL '20 minutes',
                    expires_at = clock_timestamp()
                        - INTERVAL '10 minutes'
                WHERE user_id = :user_id
            """),
            {"user_id": user_id},
        )

        db.commit()

        assert not service.verify_email(email, otp)

        print("[PASS] Expired OTP rejected.")

        # TEST 14: Email delivery failure

        user_id, email = create_user(db)

        mail.send_verification_email.side_effect = (
            EmailDeliveryError("Simulated delivery failure")
        )

        try:

            service.request_verification(email)

        except EmailDeliveryError:

            pass

        else:

            raise AssertionError(
                "Delivery failure was not propagated."
            )

        assert get_challenge(db, user_id) is None

        print("[PASS] Failed email challenge revoked.")

        print("[PASS] All 14 verification service checks completed.")


if __name__ == "__main__":

    try:
        run_tests()
    finally:
        engine.dispose()
