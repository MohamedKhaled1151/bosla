from concurrent.futures import ThreadPoolExecutor
from queue import Queue
from time import monotonic, sleep

from sqlalchemy import text
from sqlalchemy.exc import DBAPIError

from app.db.session import engine


PARAMS = {
    "user_id": "f19b8e3c-de8c-487e-820b-ee04399557bc",
    "activity_id": "4c10c732-ccaf-4929-9b0d-4600216c96ff",
    "session_id": "1c84a3f0-21fd-42b8-9f03-65b4099b5f0b",
}


INSERT_PRESENCE = text("""
    INSERT INTO public.presence_checks (
        session_id,
        requested_at,
        expires_at,
        responded_at,
        status
    )
    VALUES (
        :session_id,
        '2026-12-09 00:09:15+00',
        '2026-12-09 00:14:15+00',
        '2026-12-09 00:11:15+00',
        'confirmed'
    )
""")


INSERT_PAUSE = text("""
    INSERT INTO public.session_pauses (
        session_id,
        paused_at,
        resumed_at
    )
    VALUES (
        :session_id,
        '2026-12-09 00:09:15+00',
        '2026-12-09 00:14:15+00'
    )
""")


SHORTEN_SESSION = text("""
    UPDATE public.time_sessions

    SET ended_at = '2026-12-08 23:54:15+00'

    WHERE id = :session_id
      AND user_id = :user_id
      AND activity_id = :activity_id
""")


RESTORE_SESSION = text("""
    UPDATE public.time_sessions

    SET ended_at = '2026-12-09 00:24:15+00'

    WHERE id = :session_id
      AND user_id = :user_id
      AND activity_id = :activity_id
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


def verify_state(
    expected_end,
    expected_presence,
    expected_pauses
):

    with engine.connect() as connection:

        configure(connection)

        result = connection.execute(
            text("""
                SELECT
                    started_at,
                    ended_at,
                    status
                FROM public.time_sessions
                WHERE id = :session_id
                  AND user_id = :user_id
                  AND activity_id = :activity_id
            """),
            PARAMS
        ).mappings().one()

        require(
            str(result["started_at"])
            == "2026-12-08 23:24:15+00:00",
            "Unexpected session start"
        )

        require(
            str(result["ended_at"]) == expected_end,
            "Unexpected session end"
        )

        require(
            result["status"] == "completed",
            "Unexpected session status"
        )

        presence_count = connection.scalar(
            text("""
                SELECT COUNT(*)
                FROM public.presence_checks
                WHERE session_id = :session_id
            """),
            PARAMS
        )

        pause_count = connection.scalar(
            text("""
                SELECT COUNT(*)
                FROM public.session_pauses
                WHERE session_id = :session_id
            """),
            PARAMS
        )

        require(
            presence_count == expected_presence,
            "Unexpected presence records"
        )

        require(
            pause_count == expected_pauses,
            "Unexpected pause records"
        )

        invalid_presence = connection.scalar(
            text("""
                SELECT COUNT(*)
                FROM public.presence_checks p
                JOIN public.time_sessions s
                    ON s.id = p.session_id
                WHERE s.id = :session_id
                  AND (
                      p.requested_at < s.started_at
                      OR p.requested_at > s.ended_at
                      OR p.responded_at > s.ended_at
                  )
            """),
            PARAMS
        )

        invalid_pauses = connection.scalar(
            text("""
                SELECT COUNT(*)
                FROM public.session_pauses p
                JOIN public.time_sessions s
                    ON s.id = p.session_id
                WHERE s.id = :session_id
                  AND (
                      p.paused_at < s.started_at
                      OR p.paused_at > s.ended_at
                      OR p.resumed_at > s.ended_at
                      OR p.resumed_at IS NULL
                  )
            """),
            PARAMS
        )

        require(
            invalid_presence == 0,
            "Invalid presence records detected"
        )

        require(
            invalid_pauses == 0,
            "Invalid pause records detected"
        )


def reset_test_data():

    with engine.begin() as connection:

        configure(connection)

        connection.execute(
            text("""
                DELETE FROM public.presence_checks
                WHERE session_id = :session_id
                  AND requested_at =
                      '2026-12-09 00:09:15+00'
                  AND expires_at =
                      '2026-12-09 00:14:15+00'
            """),
            PARAMS
        )

        connection.execute(
            text("""
                DELETE FROM public.session_pauses
                WHERE session_id = :session_id
                  AND paused_at =
                      '2026-12-09 00:09:15+00'
                  AND resumed_at =
                      '2026-12-09 00:14:15+00'
            """),
            PARAMS
        )

        result = connection.execute(
            RESTORE_SESSION,
            PARAMS
        )

        require(
            result.rowcount == 1,
            "Session restoration failed"
        )


def concurrent_operation(statement, ready):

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

            connection.execute(
                statement,
                PARAMS
            )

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

            return sqlstate, message

        finally:

            connection.rollback()


def run_scenario(
    label,
    first_statement,
    second_statement,
    expected_message
):

    ready = Queue()

    with ThreadPoolExecutor(max_workers=1) as executor:

        with engine.connect() as connection_a:

            connection_a = (
                connection_a.execution_options(
                    isolation_level="READ COMMITTED"
                )
            )

            try:

                configure(connection_a)

                pid_a = connection_a.scalar(
                    text("SELECT pg_backend_pid()")
                )

                result = connection_a.execute(
                    first_statement,
                    PARAMS
                )

                require(
                    result.rowcount == 1,
                    "First operation failed"
                )

                print(
                    f"[PASS] {label} - First Operation"
                )

                future = executor.submit(
                    concurrent_operation,
                    second_statement,
                    ready
                )

                pid_b = ready.get(timeout=5)

                require(
                    pid_a != pid_b,
                    "Connections are not independent"
                )

                deadline = monotonic() + 5

                blocked = False

                while monotonic() < deadline:

                    blocked = connection_a.scalar(
                        text("""
                            SELECT :pid_a = ANY(
                                pg_blocking_pids(:pid_b)
                            )
                        """),
                        {
                            "pid_a": pid_a,
                            "pid_b": pid_b
                        }
                    )

                    if blocked:
                        break

                    if future.done():
                        break

                    sleep(0.1)

                require(
                    blocked,
                    "Concurrent operation was not blocked"
                )

                print(
                    f"[PASS] {label} - Lock Verified"
                )

                connection_a.commit()

                print(
                    f"[PASS] {label} - First Commit"
                )

                sqlstate, message = future.result(
                    timeout=20
                )

                require(
                    sqlstate == "P0001"
                    and message == expected_message,
                    f"Unexpected result: "
                    f"{sqlstate} - {message}"
                )

                print(
                    f"[PASS] {label} - "
                    "Conflict Rejected After Commit"
                )

            finally:

                connection_a.rollback()


def validate_session_concurrency():

    print("=" * 65)
    print("BOSLA - SESSION CONCURRENCY VALIDATION")
    print("=" * 65)

    original_end = "2026-12-09 00:24:15+00:00"
    shortened_end = "2026-12-08 23:54:15+00:00"

    try:

        verify_state(original_end, 0, 0)

        print("[PASS] Initial Test Data Verification")

    except Exception as error:

        print(f"[FAIL] Initial State: {error}")

        return False

    passed = False

    try:

        # Scenario A: Presence first

        run_scenario(
            "Scenario A",
            INSERT_PRESENCE,
            SHORTEN_SESSION,
            "Session boundaries conflict with existing presence checks"
        )

        verify_state(original_end, 1, 0)

        print("[PASS] Scenario A - Data Integrity")

        reset_test_data()


        # Scenario B: Session modification first

        verify_state(original_end, 0, 0)

        run_scenario(
            "Scenario B",
            SHORTEN_SESSION,
            INSERT_PRESENCE,
            "Presence check cannot occur after session"
        )

        verify_state(shortened_end, 0, 0)

        print("[PASS] Scenario B - Data Integrity")

        reset_test_data()


        # Scenario C: Pause first

        verify_state(original_end, 0, 0)

        run_scenario(
            "Scenario C",
            INSERT_PAUSE,
            SHORTEN_SESSION,
            "Session boundaries conflict with existing pauses"
        )

        verify_state(original_end, 0, 1)

        print("[PASS] Scenario C - Data Integrity")

        reset_test_data()


        # Scenario D: Session modification first

        verify_state(original_end, 0, 0)

        run_scenario(
            "Scenario D",
            SHORTEN_SESSION,
            INSERT_PAUSE,
            "Pause must be within session boundaries"
        )

        verify_state(shortened_end, 0, 0)

        print("[PASS] Scenario D - Data Integrity")

        passed = True

    except Exception as error:

        print(f"[FAIL] {type(error).__name__}: {error}")

    finally:

        try:

            reset_test_data()

            verify_state(original_end, 0, 0)

            print("[PASS] Original Session Restored")

            print("[PASS] Temporary Records Cleanup")

        except Exception as error:

            print(f"[FAIL] Cleanup: {error}")

            passed = False

    print("=" * 65)

    if passed:

        print("SESSION CONCURRENCY VALIDATION: PASSED")

    else:

        print("SESSION CONCURRENCY VALIDATION: FAILED")

    print("=" * 65)

    return passed


if __name__ == "__main__":

    raise SystemExit(
        0 if validate_session_concurrency() else 1
    )