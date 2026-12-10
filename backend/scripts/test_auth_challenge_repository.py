from datetime import timedelta
from uuid import uuid4

from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.otp import generate_otp, hash_otp
from app.repositories.auth_challenge_repository import (
    AuthChallengeRepository,
)


engine = create_engine(
    settings.DATABASE_URL.set(
        database="bosla_migration_final_test"
    ),
    hide_parameters=True,
)


def run_tests():

    with Session(engine) as db:

        try:

            database = db.execute(
                text("SELECT current_database()")
            ).scalar_one()

            role = db.execute(
                text("SELECT current_user")
            ).scalar_one()

            assert database == "bosla_migration_final_test"
            assert role == "bosla_backend"

            print("[PASS] Test database and role verified.")

            repository = AuthChallengeRepository(db)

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
                {
                    "email": f"repo-test-{uuid4()}@example.com"
                },
            ).scalar_one()

            assert repository.lock_user(user_id) == user_id

            print("[PASS] User locking verified.")

            now = db.execute(
                text("SELECT clock_timestamp()")
            ).scalar_one()

            purpose = "email_verification"
            challenge_id = uuid4()

            otp = generate_otp()

            secret_hash = hash_otp(
                otp,
                challenge_id,
                purpose,
                settings.OTP_SECRET_KEY.get_secret_value(),
            )

            challenge = repository.create(
                challenge_id=challenge_id,
                user_id=user_id,
                purpose=purpose,
                secret_hash=secret_hash,
                expires_at=now + timedelta(minutes=10),
            )

            assert challenge["id"] == challenge_id

            print("[PASS] Challenge creation verified.")

            stored = repository.get_open_challenge(
                user_id,
                purpose,
            )

            assert stored is not None
            assert stored["secret_hash"] == secret_hash

            print("[PASS] Challenge retrieval verified.")

            for attempt in range(1, 6):

                result = repository.increment_failed_attempts(
                    challenge_id
                )

                assert result is not None
                assert result["failed_attempts"] == attempt

                if attempt < 5:
                    assert result["revoked_at"] is None

            assert result["revoked_at"] is not None

            print("[PASS] Failed attempts tracking verified.")
            print("[PASS] Automatic challenge revocation verified.")

            assert not repository.consume(challenge_id)

            print("[PASS] Revoked challenge consumption blocked.")

            assert repository.increment_failed_attempts(
                challenge_id
            ) is None

            print("[PASS] Additional attempts blocked.")

            new_id = uuid4()

            repository.create(
                challenge_id=new_id,
                user_id=user_id,
                purpose=purpose,
                secret_hash=hash_otp(
                    generate_otp(),
                    new_id,
                    purpose,
                    settings.OTP_SECRET_KEY.get_secret_value(),
                ),
                expires_at=now + timedelta(minutes=10),
            )

            assert repository.consume(new_id)

            print("[PASS] Valid challenge consumed.")

            assert not repository.consume(new_id)

            print("[PASS] Challenge reuse blocked.")

            assert repository.get_open_challenge(
                user_id,
                purpose,
            ) is None

            print("[PASS] Consumed challenge excluded.")

            replacement_id = uuid4()

            repository.create(
                challenge_id=replacement_id,
                user_id=user_id,
                purpose=purpose,
                secret_hash=hash_otp(
                    generate_otp(),
                    replacement_id,
                    purpose,
                    settings.OTP_SECRET_KEY.get_secret_value(),
                ),
                expires_at=now + timedelta(minutes=10),
            )

            assert repository.revoke_open_challenges(
                user_id,
                purpose,
            ) == 1

            assert repository.get_open_challenge(
                user_id,
                purpose,
            ) is None

            print("[PASS] Open challenge revocation verified.")

            expired_id = uuid4()

            repository.create(
                challenge_id=expired_id,
                user_id=user_id,
                purpose=purpose,
                secret_hash=hash_otp(
                    generate_otp(),
                    expired_id,
                    purpose,
                    settings.OTP_SECRET_KEY.get_secret_value(),
                ),
                expires_at=now + timedelta(seconds=30),
            )

            db.execute(
                text("""
                    UPDATE public.auth_challenges
                    SET created_at = clock_timestamp()
                            - INTERVAL '10 minutes',
                        expires_at = clock_timestamp()
                            - INTERVAL '1 minute'
                    WHERE id = :id
                """),
                {"id": expired_id},
            )

            assert not repository.consume(expired_id)

            print("[PASS] Expired challenge rejected.")

            print("[PASS] All 13 repository checks completed.")

        finally:

            db.rollback()

            print("[PASS] Test transaction rolled back.")


if __name__ == "__main__":
    try:
        run_tests()
    finally:
        engine.dispose()
