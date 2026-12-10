from uuid import uuid4
from secrets import token_hex

from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.repositories.auth_security_event_repository import (
    AuthSecurityEventRepository,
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

            repository = AuthSecurityEventRepository(db)

            identifier = token_hex(32)
            other_identifier = token_hex(32)

            ip = "2001:db8:" + ":".join(
                token_hex(2) for _ in range(6)
            )

            event_id = repository.create(
                event_type="login",
                outcome="failure",
                identifier_hash=identifier,
                ip_address=ip,
                user_agent="Bosla Security Test",
            )

            assert event_id is not None

            print("[PASS] Security event created.")

            repository.create(
                event_type="login",
                outcome="failure",
                identifier_hash=identifier,
                ip_address=ip,
            )

            repository.create(
                event_type="login",
                outcome="success",
                identifier_hash=identifier,
                ip_address=ip,
            )

            assert repository.count_recent_events(
                event_type="login",
                identifier_hash=identifier,
                window_seconds=300,
            ) == 3

            print("[PASS] Recent events counted.")

            assert repository.count_recent_events(
                event_type="login",
                identifier_hash=identifier,
                window_seconds=300,
                outcome="failure",
            ) == 2

            print("[PASS] Failed events counted.")

            assert repository.count_recent_events(
                event_type="login",
                identifier_hash=identifier,
                window_seconds=300,
                outcome="success",
            ) == 1

            print("[PASS] Successful events counted.")

            assert repository.count_recent_events(
                event_type="login",
                identifier_hash=other_identifier,
                window_seconds=300,
            ) == 0

            print("[PASS] Identifier isolation verified.")

            assert repository.count_recent_ip_events(
                event_type="login",
                ip_address=ip,
                window_seconds=300,
            ) == 3

            print("[PASS] IP event counting verified.")

            assert repository.count_recent_events(
                event_type="password_reset",
                identifier_hash=identifier,
                window_seconds=300,
            ) == 0

            print("[PASS] Event type isolation verified.")

            try:

                repository.count_recent_events(
                    event_type="login",
                    identifier_hash=identifier,
                    window_seconds=0,
                )

            except ValueError:

                print("[PASS] Invalid time window rejected.")

            else:

                raise AssertionError(
                    "Invalid time window accepted."
                )

            print("[PASS] All 9 security event checks completed.")

        finally:

            db.rollback()

            print("[PASS] Test transaction rolled back.")


if __name__ == "__main__":

    try:
        run_tests()
    finally:
        engine.dispose()
