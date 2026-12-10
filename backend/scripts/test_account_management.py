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

    base = "/api/v1/auth"

    ip = "2001:db8:" + ":".join(
        token_hex(2) for _ in range(6)
    )

    try:

        with (
            TestClient(app, client=(ip, 50000)) as client,

            patch(
                "app.core.email.EmailService.send_verification_email"
            ) as mail,
        ):

            def create_account():

                email = f"account-test-{uuid4()}@example.com"
                password = token_hex(20)

                credentials = {
                    "email": email,
                    "password": password,
                }

                response = client.post(
                    f"{base}/register",
                    json=credentials,
                )

                assert response.status_code == 201

                user_id = response.json()["id"]

                response = client.post(
                    f"{base}/email/request",
                    json={"email": email},
                )

                assert response.status_code == 202

                otp = mail.call_args.args[1]

                response = client.post(
                    f"{base}/email/verify",
                    json={
                        "email": email,
                        "otp": otp,
                    },
                )

                assert response.status_code == 200

                return credentials, user_id


            def login(credentials):

                response = client.post(
                    f"{base}/login",
                    json=credentials,
                )

                assert response.status_code == 200

                return response.json()


            def headers(tokens):

                return {
                    "Authorization":
                        f"Bearer {tokens['access_token']}"
                }


            def assert_revoked(tokens):

                response = client.get(
                    f"{base}/me",
                    headers=headers(tokens),
                )

                assert response.status_code == 401

                response = client.post(
                    f"{base}/refresh",
                    json={
                        "refresh_token":
                            tokens["refresh_token"]
                    },
                )

                assert response.status_code == 401


            # Logout all devices

            credentials, user_id = create_account()

            device_one = login(credentials)
            device_two = login(credentials)

            response = client.post(
                f"{base}/logout-all",
                headers=headers(device_one),
            )

            assert response.status_code == 200

            print("[PASS] Logout all devices completed.")

            assert_revoked(device_one)
            assert_revoked(device_two)

            print("[PASS] All device sessions revoked.")

            tokens = login(credentials)

            print("[PASS] New login after global logout.")

            # Change password revocation

            new_password = token_hex(20)

            response = client.post(
                f"{base}/password/change",
                headers=headers(tokens),
                json={
                    "current_password":
                        credentials["password"],
                    "new_password": new_password,
                },
            )

            assert response.status_code == 200

            assert_revoked(tokens)

            print("[PASS] Password change revoked old sessions.")

            credentials["password"] = new_password

            tokens = login(credentials)

            # Wrong password confirmation

            response = client.post(
                f"{base}/account/deactivate",
                headers=headers(tokens),
                json={"password": "wrong-password"},
            )

            assert response.status_code == 400

            assert client.get(
                f"{base}/me",
                headers=headers(tokens),
            ).status_code == 200

            print("[PASS] Invalid account confirmation rejected.")

            # Account deactivation

            response = client.post(
                f"{base}/account/deactivate",
                headers=headers(tokens),
                json={"password": new_password},
            )

            assert response.status_code == 200

            assert_revoked(tokens)

            print("[PASS] Account deactivation completed.")

            response = client.post(
                f"{base}/login",
                json=credentials,
            )

            assert response.status_code == 401

            print("[PASS] Deactivated account login blocked.")

            # Account deletion

            credentials, user_id = create_account()

            tokens = login(credentials)

            response = client.post(
                f"{base}/account/delete",
                headers=headers(tokens),
                json={
                    "password": credentials["password"]
                },
            )

            assert response.status_code == 200

            assert_revoked(tokens)

            print("[PASS] Deleted account sessions revoked.")

            with Session(engine) as db:

                user = db.execute(
                    text("""
                        SELECT
                            status,
                            deleted_at,
                            password_hash,
                            session_version
                        FROM public.users
                        WHERE id = :id
                    """),
                    {"id": user_id},
                ).mappings().one()

                assert user["status"] == "deleted"
                assert user["deleted_at"] is not None
                assert user["password_hash"] is None
                assert user["session_version"] > 1

            print("[PASS] Account soft deletion persisted.")

            response = client.post(
                f"{base}/login",
                json=credentials,
            )

            assert response.status_code == 401

            print("[PASS] Deleted account login blocked.")

        print("[PASS] All 10 account management checks completed.")

    finally:

        app.dependency_overrides.pop(get_db, None)
        engine.dispose()


if __name__ == "__main__":
    run_tests()
