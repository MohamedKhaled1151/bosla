from uuid import uuid4

from fastapi import HTTPException

from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.core.config import settings

from app.services.auth_guard_service import (
    AuthGuardService,
)


engine = create_engine(
    settings.DATABASE_URL.set(
        database="bosla_migration_final_test"
    ),
    hide_parameters=True,
)


def random_ip():

    return str(
        __import__("ipaddress").IPv6Address(
            (0x20010DB8 << 96)
            | (uuid4().int & ((1 << 96) - 1))
        )
    )


def expect_block(callback, expected_status=429):

    try:

        callback()

    except HTTPException as error:

        assert error.status_code == expected_status

    else:

        raise AssertionError(
            "Expected authentication protection."
        )


def run_tests():

    with Session(engine) as db:

        assert db.execute(
            text("SELECT current_database()")
        ).scalar_one() == "bosla_migration_final_test"

        assert db.execute(
            text("SELECT current_user")
        ).scalar_one() == "bosla_backend"

        print("[PASS] Test database and role verified.")

        guard = AuthGuardService(db)

        email = f"guard-{uuid4()}@example.com"

        ip = random_ip()

        assert (
            guard.identifier_hash(email)
            == guard.identifier_hash(email.upper())
        )

        print("[PASS] Email normalization verified.")

        assert email not in guard.identifier_hash(email)

        print("[PASS] Email identifier protected.")

        for _ in range(10):

            admission = guard.reserve(
                "login",
                email,
                ip,
            )

            guard.record(
                admission,
                "failure",
            )

        expect_block(
            lambda: guard.reserve(
                "login",
                email,
                ip,
            )
        )

        print("[PASS] Login account rate limit enforced.")

        expect_block(
            lambda: guard.reserve(
                "login",
                email,
                random_ip(),
            )
        )

        print("[PASS] Account limit survives IP changes.")

        admission = guard.reserve(
            "login",
            f"other-{uuid4()}@example.com",
            random_ip(),
        )

        guard.record(
            admission,
            "success",
        )

        print("[PASS] Independent account remains accessible.")

        ip = random_ip()

        for _ in range(30):

            guard.reserve(
                "login",
                f"ip-test-{uuid4()}@example.com",
                ip,
            )

        expect_block(
            lambda: guard.reserve(
                "login",
                f"blocked-{uuid4()}@example.com",
                ip,
            )
        )

        print("[PASS] Login IP rate limit enforced.")

        ip = random_ip()

        for _ in range(10):

            guard.reserve(
                "registration",
                f"register-{uuid4()}@example.com",
                ip,
            )

        expect_block(
            lambda: guard.reserve(
                "registration",
                f"blocked-{uuid4()}@example.com",
                ip,
            )
        )

        print("[PASS] Registration IP rate limit enforced.")

        email = f"register-account-{uuid4()}@example.com"

        for _ in range(5):

            guard.reserve(
                "registration",
                email,
                random_ip(),
            )

        expect_block(
            lambda: guard.reserve(
                "registration",
                email,
                random_ip(),
            )
        )

        print("[PASS] Registration account limit enforced.")

        expect_block(
            lambda: guard.reserve(
                "login",
                email,
                "invalid-ip",
            ),
            400,
        )

        print("[PASS] Invalid client IP rejected.")

        assert (
            guard.normalize_ip("::ffff:192.0.2.1")
            == "192.0.2.1"
        )

        print("[PASS] IPv4 mapped address normalized.")

        audit_count = db.execute(
            text("""
                SELECT COUNT(*)

                FROM public.auth_security_events

                WHERE event_type = :event_type
                  AND identifier_hash = :identifier
                  AND outcome = 'success'
                  AND metadata->>'phase' = 'result'
            """),
            {
                "event_type": admission["event_type"],
                "identifier": admission["identifier"],
            },
        ).scalar_one()

        assert audit_count == 1

        print("[PASS] Authentication audit result persisted.")

        print("[PASS] All 12 authentication guard checks completed.")


if __name__ == "__main__":

    try:
        run_tests()
    finally:
        engine.dispose()
