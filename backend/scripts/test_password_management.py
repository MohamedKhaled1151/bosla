from uuid import uuid4
from secrets import token_hex
from unittest.mock import patch

from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.main import app
from app.core.config import settings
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

    email = f"password-test-{uuid4()}@example.com"

    old_password = token_hex(20)
    reset_password = token_hex(20)
    changed_password = token_hex(20)

    ip = "2001:db8:" + ":".join(
        token_hex(2) for _ in range(6)
    )

    base = "/api/v1/auth"

    try:

        with (
            TestClient(app, client=(ip, 50000)) as client,

            patch(
                "app.core.email.EmailService.send_verification_email"
            ) as verification_mail,

            patch(
                "app.core.email.EmailService.send_password_reset_email"
            ) as reset_mail,
        ):

            def login(password):

                return client.post(
                    f"{base}/login",
                    json={
                        "email": email,
                        "password": password,
                    },
                )

            response = client.post(
                f"{base}/register",
                json={
                    "email": email,
                    "password": old_password,
                },
            )

            assert response.status_code == 201

            response = client.post(
                f"{base}/email/request",
                json={"email": email},
            )

            assert response.status_code == 202

            otp = verification_mail.call_args.args[1]

            response = client.post(
                f"{base}/email/verify",
                json={"email": email, "otp": otp},
            )

            assert response.status_code == 200

            response = login(old_password)
            assert response.status_code == 200

            old_tokens = response.json()

            print("[PASS] Verified test account prepared.")

            response = client.post(
                f"{base}/password/forgot",
                json={"email": email},
            )

            assert response.status_code == 202
            reset_mail.assert_called_once()

            otp = reset_mail.call_args.args[1]

            print("[PASS] Password reset OTP requested.")

            generic_response = response.json()

            reset_mail.reset_mock()

            response = client.post(
                f"{base}/password/forgot",
                json={"email": f"{uuid4()}@example.com"},
            )

            assert response.status_code == 202
            assert response.json() == generic_response
            reset_mail.assert_not_called()

            print("[PASS] Unknown account response protected.")

            wrong_otp = (
                "000000" if otp != "000000" else "111111"
            )

            response = client.post(
                f"{base}/password/reset",
                json={
                    "email": email,
                    "otp": wrong_otp,
                    "new_password": reset_password,
                },
            )

            assert response.status_code == 400

            print("[PASS] Incorrect reset OTP rejected.")

            response = client.post(
                f"{base}/password/reset",
                json={
                    "email": email,
                    "otp": otp,
                    "new_password": reset_password,
                },
            )

            assert response.status_code == 200

            print("[PASS] Password reset completed.")

            response = client.get(
                f"{base}/me",
                headers={
                    "Authorization":
                        f"Bearer {old_tokens['access_token']}"
                },
            )

            assert response.status_code == 401

            print("[PASS] Old access token revoked after reset.")


            response = client.post(
                f"{base}/password/reset",
                json={
                    "email": email,
                    "otp": otp,
                    "new_password": changed_password,
                },
            )

            assert response.status_code == 400

            print("[PASS] Reset OTP replay blocked.")

            assert login(old_password).status_code == 401

            print("[PASS] Previous password rejected.")

            response = client.post(
                f"{base}/refresh",
                json={
                    "refresh_token": old_tokens["refresh_token"]
                },
            )

            assert response.status_code == 401

            print("[PASS] Previous refresh session revoked.")

            response = login(reset_password)

            assert response.status_code == 200

            new_tokens = response.json()

            print("[PASS] Login using reset password.")

            headers = {
                "Authorization":
                    f"Bearer {new_tokens['access_token']}"
            }

            response = client.post(
                f"{base}/password/change",
                json={
                    "current_password": reset_password,
                    "new_password": changed_password,
                },
            )

            assert response.status_code == 401

            print("[PASS] Unauthorized password change blocked.")

            response = client.post(
                f"{base}/password/change",
                headers=headers,
                json={
                    "current_password": old_password,
                    "new_password": changed_password,
                },
            )

            assert response.status_code == 400

            print("[PASS] Incorrect current password rejected.")

            response = client.post(
                f"{base}/password/change",
                headers=headers,
                json={
                    "current_password": reset_password,
                    "new_password": changed_password,
                },
            )

            assert response.status_code == 200

            print("[PASS] Password change completed.")

            assert login(reset_password).status_code == 401
            assert login(changed_password).status_code == 200

            print("[PASS] Updated credentials verified.")

            response = client.post(
                f"{base}/refresh",
                json={
                    "refresh_token":
                        new_tokens["refresh_token"]
                },
            )

            assert response.status_code == 401

            print("[PASS] Sessions revoked after password change.")

        print("[PASS] All 15 password management checks completed.")

    finally:

        app.dependency_overrides.pop(get_db, None)
        engine.dispose()


if __name__ == "__main__":
    run_tests()
