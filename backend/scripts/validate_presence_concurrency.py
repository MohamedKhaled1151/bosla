from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta
from queue import Queue
from time import monotonic, sleep
from uuid import uuid4

from sqlalchemy import text
from sqlalchemy.exc import DBAPIError

from app.db.session import engine

USER_ID = "5709ba38-1af8-440a-aa65-e608a9246d10"

USER_EMAIL = (
    "presence.concurrency."
    "3855b476-3cdf-49ac-9e0e-eba6ce371e42"
    "@example.com"
)

ACTIVITY_ID = "4d374304-a2dc-4a2e-beab-4f43074527f3"

SESSION_D_ID = "1c564b2e-1001-4e06-b079-63e995df4aec"

PRESENCE_D_ID = "8fbb65a8-5061-4ad0-914e-031be81357a3"

INSERT_PRESENCE = text("""
    INSERT INTO public.presence_checks (
        id,
        session_id,
        requested_at,
        expires_at
    )
    VALUES (
        :presence_id,
        :session_id,
        :requested_at,
        :expires_at
    )
""")

CLOSE_SESSION = text("""
    UPDATE public.time_sessions
    SET
        status = 'completed',
        ended_at = :session_end
    WHERE id = :session_id
      AND user_id = :user_id
      AND ended_at IS NULL
""")

CONFIRM_PRESENCE = text("""
    UPDATE public.presence_checks
    SET
        status = 'confirmed',
        responded_at = :responded_at
    WHERE id = :presence_id
      AND session_id = :session_id
""")

LOCK_SESSION = text("""
    SELECT id
    FROM public.time_sessions
    WHERE id = :session_id
      AND user_id = :user_id
    FOR UPDATE
""")

def require(condition, message):

    if not condition:
        raise RuntimeError(message)

def configure(connection):

    connection.execute(
        text("SET LOCAL lock_timeout = '15s'")
    )

    connection.execute(
        text("SET LOCAL statement_timeout = '20s'")
    )

    connection.execute(
        text("SET LOCAL TIME ZONE 'UTC'")
    )

    role = connection.scalar(
        text("SELECT current_user")
    )

    require(
        role == "bosla_backend",
        "Unexpected database role"
    )

def verify_test_user():

    with engine.connect() as connection:

        configure(connection)

        user = connection.execute(
            text("""
                SELECT email
                FROM public.users
                WHERE id = :user_id
            """),
            {"user_id": USER_ID}
        ).scalar_one()

        require(
            user == USER_EMAIL,
            "Test user identity mismatch"
        )

        activity = connection.scalar(
            text("""
                SELECT COUNT(*)
                FROM public.activities
                WHERE id = :activity_id
                  AND user_id = :user_id
                  AND name = 'Presence Concurrency Test'
            """),
            {
                "activity_id": ACTIVITY_ID,
                "user_id": USER_ID
            }
        )

        require(
            activity == 1,
            "Test activity identity mismatch"
        )

    print("[PASS] Test Data Identity Verification")

def execute_operation(connection, operation, params):

    if operation == "confirm":

        # Acquire the parent lock before updating
        # the presence request.

        connection.execute(
            LOCK_SESSION,
            params
        ).scalar_one()

        result = connection.execute(
            CONFIRM_PRESENCE,
            params
        )

    elif operation == "insert":

        result = connection.execute(
            INSERT_PRESENCE,
            params
        )

    elif operation == "close":

        result = connection.execute(
            CLOSE_SESSION,
            params
        )

    else:

        raise RuntimeError("Unknown operation")

    require(
        result.rowcount == 1,
        "Unexpected affected row count"
    )

def second_operation(operation, params, ready):

    with engine.connect() as connection:

        connection = connection.execution_options(
            isolation_level="READ COMMITTED"
        )

        try:

            configure(connection)

            pid = connection.scalar(
                text("SELECT pg_backend_pid()")
            )

            ready.put(pid)

            execute_operation(
                connection,
                operation,
                params
            )

            connection.commit()

            return "ACCEPTED", None

        except DBAPIError as error:

            sqlstate = getattr(
                error.orig,
                "sqlstate",
                None
            )

            message = getattr(
                getattr(error.orig, "diag", None),
                "message_primary",
                str(error.orig)
            )

            connection.rollback()

            return sqlstate, message

        finally:

            connection.rollback()

def run_scenario(
    label,
    first_operation,
    next_operation,
    params,
    expected_message=None
):

    ready = Queue()

    print(f"\n--- {label} ---")

    with ThreadPoolExecutor(max_workers=1) as executor:

        with engine.connect() as connection:

            connection = connection.execution_options(
                isolation_level="READ COMMITTED"
            )

            try:

                configure(connection)

                first_pid = connection.scalar(
                    text("SELECT pg_backend_pid()")
                )

                execute_operation(
                    connection,
                    first_operation,
                    params
                )

                print("[PASS] First Operation")

                future = executor.submit(
                    second_operation,
                    next_operation,
                    params,
                    ready
                )

                second_pid = ready.get(timeout=5)

                require(
                    first_pid != second_pid,
                    "Connections are not independent"
                )

                deadline = monotonic() + 5

                blocked = False

                while monotonic() < deadline:

                    blocked = connection.scalar(
                        text("""
                            SELECT :first_pid = ANY(
                                pg_blocking_pids(:second_pid)
                            )
                        """),
                        {
                            "first_pid": first_pid,
                            "second_pid": second_pid
                        }
                    )

                    if blocked or future.done():
                        break

                    sleep(0.1)

                require(
                    blocked,
                    "Expected row lock was not detected"
                )

                print("[PASS] Concurrent Lock Verified")

                connection.commit()

                print("[PASS] First Transaction Committed")

                sqlstate, message = future.result(
                    timeout=25
                )

                require(
                    sqlstate != "40P01",
                    f"Deadlock detected: {message}"
                )

                require(
                    sqlstate != "55P03",
                    f"Lock timeout detected: {message}"
                )

                if expected_message is None:

                    require(
                        sqlstate == "ACCEPTED",
                        f"Unexpected rejection: {message}"
                    )

                    print(
                        "[PASS] Second Transaction Committed"
                    )

                else:

                    require(
                        sqlstate == "P0001"
                        and message == expected_message,
                        f"Unexpected result: "
                        f"{sqlstate} - {message}"
                    )

                    print(
                        "[PASS] Invalid Operation Rejected"
                    )

                print(
                    "[PASS] No Deadlock in Tested Scenario"
                )

            finally:

                connection.rollback()

def prepare_active_session(create_presence=False):

    session_id = str(uuid4())

    presence_id = str(uuid4())

    with engine.begin() as connection:

        configure(connection)

        active_count = connection.scalar(
            text("""
                SELECT COUNT(*)
                FROM public.time_sessions
                WHERE user_id = :user_id
                  AND ended_at IS NULL
            """),
            {"user_id": USER_ID}
        )

        require(
            active_count == 0,
            "Previous test session is still active"
        )

        started_at = connection.scalar(
            text("SELECT clock_timestamp()")
        )

        connection.execute(
            text("""
                INSERT INTO public.time_sessions (
                    id,
                    user_id,
                    activity_id,
                    started_at
                )
                VALUES (
                    :session_id,
                    :user_id,
                    :activity_id,
                    :started_at
                )
            """),
            {
                "session_id": session_id,
                "user_id": USER_ID,
                "activity_id": ACTIVITY_ID,
                "started_at": started_at
            }
        )

        params = {
            "user_id": USER_ID,
            "session_id": session_id,
            "presence_id": presence_id,
            "requested_at": started_at,
            "expires_at": (
                started_at + timedelta(minutes=30)
            ),
            "responded_at": started_at,
        }

        if create_presence:

            connection.execute(
                INSERT_PRESENCE,
                params
            )

        params["session_end"] = connection.scalar(
            text("SELECT clock_timestamp()")
        )

    print(f"[INFO] Test Session ID: {session_id}")

    print(f"[INFO] Test Presence ID: {presence_id}")

    return params

def verify_state(params, expected_status):

    with engine.connect() as connection:

        configure(connection)

        session = connection.execute(
            text("""
                SELECT status, ended_at
                FROM public.time_sessions
                WHERE id = :session_id
                  AND user_id = :user_id
            """),
            params
        ).mappings().one()

        require(
            session["status"] == "completed"
            and session["ended_at"] == params["session_end"],
            "Session completion integrity failed"
        )

        records = connection.execute(
            text("""
                SELECT id, status, responded_at
                FROM public.presence_checks
                WHERE session_id = :session_id
            """),
            params
        ).mappings().all()

        if expected_status is None:

            require(
                len(records) == 0,
                "Unexpected presence request exists"
            )

        else:

            require(
                len(records) == 1,
                "Unexpected presence record count"
            )

            record = records[0]

            require(
                str(record["id"]) == params["presence_id"]
                and record["status"] == expected_status,
                "Unexpected final presence state"
            )

            if expected_status == "confirmed":

                require(
                    record["responded_at"]
                    == params["responded_at"],
                    "Response timestamp was not preserved"
                )

            else:

                require(
                    record["responded_at"] is None,
                    "Unexpected response timestamp"
                )

    print("[PASS] Final Data Integrity")

def validate_presence_concurrency():

    print("=" * 65)
    print("BOSLA - PRESENCE CONCURRENCY VALIDATION")
    print("=" * 65)

    try:

        verify_test_user()

        # Scenario D: Session closure first

        params_d = {
            "user_id": USER_ID,
            "session_id": SESSION_D_ID,
            "presence_id": PRESENCE_D_ID,
            "session_end": datetime.fromisoformat(
                "2026-12-09 16:55:30+00:00"
            ),
            "responded_at": datetime.fromisoformat(
                "2026-12-09 16:54:30+00:00"
            )
        }

        run_scenario(
            "Scenario D - Closure Before Confirmation",
            "close",
            "confirm",
            params_d,
            "Closed presence request cannot be modified"
        )

        verify_state(params_d, "cancelled")

        # Scenario A: Request creation first

        params_a = prepare_active_session()

        run_scenario(
            "Scenario A - Creation Before Closure",
            "insert",
            "close",
            params_a
        )

        verify_state(params_a, "cancelled")

        # Scenario B: Session closure first

        params_b = prepare_active_session()

        run_scenario(
            "Scenario B - Closure Before Creation",
            "close",
            "insert",
            params_b,
            "Ended session cannot contain pending presence requests"
        )

        verify_state(params_b, None)

        # Scenario C: Confirmation first

        params_c = prepare_active_session(
            create_presence=True
        )

        run_scenario(
            "Scenario C - Confirmation Before Closure",
            "confirm",
            "close",
            params_c
        )

        verify_state(params_c, "confirmed")

        # Final integrity verification

        with engine.connect() as connection:

            configure(connection)

            invalid_count = connection.scalar(
                text("""
                    SELECT COUNT(*)
                    FROM public.presence_checks p
                    JOIN public.time_sessions s
                        ON s.id = p.session_id
                    WHERE s.user_id = :user_id
                      AND s.ended_at IS NOT NULL
                      AND p.status = 'pending'
                """),
                {"user_id": USER_ID}
            )

            require(
                invalid_count == 0,
                "Pending requests remain in ended sessions"
            )

        print("\n[PASS] Final Lifecycle Integrity")

        print("=" * 65)
        print("PRESENCE CONCURRENCY VALIDATION: PASSED")
        print("Permanent Test Data Cleanup: PENDING")
        print("=" * 65)

        return True

    except Exception as error:

        print(f"\n[FAIL] {type(error).__name__}: {error}")

        print("PRESENCE CONCURRENCY VALIDATION: FAILED")

        print("Test Data Inspection and Cleanup: PENDING")

        return False

if __name__ == "__main__":

    raise SystemExit(
        0 if validate_presence_concurrency() else 1
    )