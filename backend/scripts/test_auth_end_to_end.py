from uuid import uuid4
from secrets import token_hex
from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.main import app
from app.core.config import settings
from app.core.security import create_access_token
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


def run_tests():

    with Session(engine) as db:

        assert db.execute(
            text("SELECT current_database()")
        ).scalar_one() == "bosla_migration_final_test"

        assert db.execute(
            text("SELECT current_user")
        ).scalar_one() == "bosla_backend"

    app.dependency_overrides[get_db] = override_get_db

    email = f"auth-e2e-{uuid4()}@example.com"
    password = token_hex(20)

    ip = "2001:db8:" + ":".join(
        token_hex(2) for _ in range(6)
    )

    credentials = {
        "email": email,
        "password": password,
    }

    base = "/api/v1/auth"

    try:

        with (
            TestClient(app, client=(ip, 50000)) as client,

            patch(
                "app.core.email.EmailService.send_verification_email"
            ) as mail,
        ):

            response = client.post(
                f"{base}/register",
                json=credentials,
            )

            assert response.status_code == 201
            assert response.json()["status"] == "pending"

            user_id = response.json()["id"]

            print("[PASS] Pending account registration.")

            response = client.post(
                f"{base}/login",
                json=credentials,
            )

            assert response.status_code == 401

            print("[PASS] Unverified login blocked.")

            test_token = create_access_token(user_id, 1)

            response = client.get(
                f"{base}/me",
                headers={
                    "Authorization": f"Bearer {test_token}"
                },
            )

            assert response.status_code == 401

            print("[PASS] Unverified API access blocked.")

            response = client.post(
                f"{base}/email/request",
                json={"email": email},
            )

            assert response.status_code == 202

            mail.assert_called_once()

            otp = mail.call_args.args[1]

            print("[PASS] Verification OTP requested.")

            response = client.post(
                f"{base}/email/verify",
                json={
                    "email": email,
                    "otp": otp,
                },
            )

            assert response.status_code == 200
            assert response.json()["verified"] is True

            print("[PASS] Email verification completed.")

            response = client.post(
                f"{base}/login",
                json=credentials,
            )

            assert response.status_code == 200

            tokens = response.json()

            access_token = tokens["access_token"]
            refresh_token = tokens["refresh_token"]

            print("[PASS] Verified account login.")

            response = client.get(
                f"{base}/me",
                headers={
                    "Authorization": f"Bearer {access_token}"
                },
            )

            assert response.status_code == 200
            assert response.json()["email"] == email
            assert response.json()["status"] == "active"

            print("[PASS] Protected API access.")

            response = client.post(
                f"{base}/refresh",
                json={"refresh_token": refresh_token},
            )

            assert response.status_code == 200

            new_tokens = response.json()

            assert new_tokens["refresh_token"] != refresh_token

            print("[PASS] Refresh token rotation.")

            response = client.post(
                f"{base}/logout",
                json={
                    "refresh_token":
                        new_tokens["refresh_token"]
                },
            )

            assert response.status_code == 200

            print("[PASS] Logout completed.")

            response = client.post(
                f"{base}/refresh",
                json={
                    "refresh_token":
                        new_tokens["refresh_token"]
                },
            )

            assert response.status_code == 401

            print("[PASS] Revoked refresh token blocked.")

        print("[PASS] All 10 authentication E2E checks completed.")

    finally:

        app.dependency_overrides.pop(get_db, None)
        engine.dispose()


if __name__ == "__main__":
    run_tests()
