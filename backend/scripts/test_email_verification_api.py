from uuid import uuid4
from secrets import token_hex
from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.main import app
from app.core.config import settings
from app.core.email import EmailDeliveryError
from app.api.dependencies import get_db


engine = create_engine(
    settings.DATABASE_URL.set(
        database="bosla_migration_final_test"
    ),
    hide_parameters=True,
)


def override_get_db():

    with Session(engine) as db:
        yield db


def create_test_user():

    email = f"api-test-{uuid4()}@example.com"

    with Session(engine) as db:

        assert db.execute(
            text("SELECT current_database()")
        ).scalar_one() == "bosla_migration_final_test"

        assert db.execute(
            text("SELECT current_user")
        ).scalar_one() == "bosla_backend"

        db.execute(
            text("""
                INSERT INTO public.users (
                    email,
                    status
                )
                VALUES (
                    :email,
                    'pending'
                )
            """),
            {"email": email},
        )

        db.commit()

    return email


def run_tests():

    app.dependency_overrides[get_db] = override_get_db

    email = create_test_user()

    client_ip = "2001:db8:" + ":".join(
        token_hex(2) for _ in range(6)
    )

    request_url = "/api/v1/auth/email/request"
    verify_url = "/api/v1/auth/email/verify"

    print("[PASS] Test database and role verified.")

    try:

        with (
            TestClient(
                app,
                client=(client_ip, 50000),
            ) as client,

            patch(
                "app.core.email.EmailService.send_verification_email"
            ) as send_email,
        ):

            response = client.post(
                request_url,
                json={"email": email},
            )

            assert response.status_code == 202

            send_email.assert_called_once()

            recipient, otp = send_email.call_args.args

            assert recipient == email
            assert len(otp) == 6

            generic_response = response.json()

            print("[PASS] Verification request endpoint verified.")

            send_email.reset_mock()

            response = client.post(
                request_url,
                json={
                    "email": f"{uuid4()}@example.com"
                },
            )

            assert response.status_code == 202
            assert response.json() == generic_response

            send_email.assert_not_called()

            print("[PASS] Unknown account response protected.")

            wrong_otp = (
                "000000" if otp != "000000" else "111111"
            )

            response = client.post(
                verify_url,
                json={
                    "email": email,
                    "otp": wrong_otp,
                },
            )

            assert response.status_code == 400

            print("[PASS] Incorrect OTP rejected by API.")

            response = client.post(
                verify_url,
                json={
                    "email": email,
                    "otp": otp,
                },
            )

            assert response.status_code == 200
            assert response.json()["verified"] is True

            print("[PASS] Correct OTP accepted by API.")

            with Session(engine) as db:

                user = db.execute(
                    text("""
                        SELECT status, email_verified_at
                        FROM public.users
                        WHERE email = :email
                    """),
                    {"email": email},
                ).mappings().one()

                assert user["status"] == "active"
                assert user["email_verified_at"] is not None

            print("[PASS] Account activation persisted.")

            response = client.post(
                verify_url,
                json={
                    "email": email,
                    "otp": otp,
                },
            )

            assert response.status_code == 400

            print("[PASS] OTP replay rejected by API.")

            response = client.post(
                verify_url,
                json={
                    "email": email,
                    "otp": "123",
                },
            )

            assert response.status_code == 422

            print("[PASS] Invalid OTP format rejected.")

            response = client.post(
                request_url,
                json={"email": "invalid-email"},
            )

            assert response.status_code == 422

            print("[PASS] Invalid email rejected.")

            response = client.post(
                request_url,
                json={
                    "email": email,
                    "unexpected_field": True,
                },
            )

            assert response.status_code == 422

            print("[PASS] Unexpected request fields rejected.")

            failed_email = create_test_user()

            send_email.side_effect = EmailDeliveryError(
                "Simulated SMTP failure"
            )

            response = client.post(
                request_url,
                json={"email": failed_email},
            )

            assert response.status_code == 202
            assert response.json() == generic_response

            print("[PASS] SMTP failure response protected.")

            with Session(engine) as db:

                challenge = db.execute(
                    text("""
                        SELECT c.revoked_at
                        FROM public.auth_challenges AS c
                        JOIN public.users AS u
                            ON u.id = c.user_id
                        WHERE u.email = :email
                    """),
                    {"email": failed_email},
                ).scalar_one()

                assert challenge is not None

            print("[PASS] Failed delivery challenge revoked.")

        print("[PASS] All 12 email verification API checks completed.")

    finally:

        app.dependency_overrides.pop(get_db, None)

        engine.dispose()


if __name__ == "__main__":
    run_tests()
