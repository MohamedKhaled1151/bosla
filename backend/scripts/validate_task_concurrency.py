from concurrent.futures import ThreadPoolExecutor
from queue import Queue
from time import monotonic, sleep
from uuid import uuid4

from sqlalchemy import text
from sqlalchemy.exc import DBAPIError

from app.db.session import engine


PARAMS = {
    "user_id": "c8befaf4-d815-4adb-85c0-b00371e9b4a5",
    "activity_a_id": "d70832d4-5129-4c62-ae6f-827b9c6bab0e",
    "activity_b_id": "a5333156-6ca7-4ec1-8cc9-1afd1a4f02ba",
    "task_id": "03b57b3a-ca9f-4a97-b264-fa425af8f9f5",
    "session_start": "2026-12-08 23:40:56+00",
    "session_end": "2026-12-09 00:10:56+00",
    "session_id": str(uuid4()),
}


INSERT_SESSION = text("""
    INSERT INTO public.time_sessions (
        id,
        user_id,
        activity_id,
        task_id,
        started_at,
        ended_at,
        status
    )
    VALUES (
        :session_id,
        :user_id,
        :activity_a_id,
        :task_id,
        :session_start,
        :session_end,
        'completed'
    )
""")


UPDATE_TASK = text("""
    UPDATE public.tasks

    SET activity_id = :activity_b_id

    WHERE id = :task_id
      AND user_id = :user_id
""")


UNLINK_SESSION = text("""
    UPDATE public.time_sessions

    SET task_id = NULL

    WHERE id = :session_id
      AND user_id = :user_id
      AND task_id = :task_id
""")


RESTORE_TASK = text("""
    UPDATE public.tasks

    SET activity_id = :activity_a_id

    WHERE id = :task_id
      AND user_id = :user_id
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
    expected_activity,
    expected_linked_sessions
):

    with engine.connect() as connection:

        configure(connection)

        task = connection.execute(
            text("""
                SELECT activity_id, title
                FROM public.tasks
                WHERE id = :task_id
                  AND user_id = :user_id
            """),
            PARAMS
        ).mappings().one()

        require(
            task["title"] == "Task Concurrency Test",
            "Unexpected test task identity"
        )

        require(
            str(task["activity_id"])
            == expected_activity,
            "Unexpected task activity"
        )

        linked_sessions = connection.scalar(
            text("""
                SELECT COUNT(*)
                FROM public.time_sessions
                WHERE task_id = :task_id
                  AND user_id = :user_id
            """),
            PARAMS
        )

        require(
            linked_sessions == expected_linked_sessions,
            "Unexpected linked session count"
        )

        invalid_sessions = connection.scalar(
            text("""
                SELECT COUNT(*)

                FROM public.time_sessions s

                JOIN public.tasks t
                    ON t.id = s.task_id
                    AND t.user_id = s.user_id

                WHERE s.user_id = :user_id

                  AND t.activity_id IS NOT NULL

                  AND t.activity_id
                      IS DISTINCT FROM s.activity_id
            """),
            PARAMS
        )

        require(
            invalid_sessions == 0,
            "Invalid task-session relationships detected"
        )


def verify_session_exists(expected_linked):

    with engine.connect() as connection:

        session = connection.execute(
            text("""
                SELECT
                    activity_id,
                    task_id
                FROM public.time_sessions
                WHERE id = :session_id
                  AND user_id = :user_id
            """),
            PARAMS
        ).mappings().one()

        require(
            str(session["activity_id"])
            == PARAMS["activity_a_id"],
            "Unexpected session activity"
        )

        if expected_linked:

            require(
                str(session["task_id"])
                == PARAMS["task_id"],
                "Session task relationship missing"
            )

        else:

            require(
                session["task_id"] is None,
                "Session unlinking failed"
            )


def reset_test_data():

    with engine.begin() as connection:

        configure(connection)

        connection.execute(
            UNLINK_SESSION,
            PARAMS
        )

        result = connection.execute(
            RESTORE_TASK,
            PARAMS
        )

        require(
            result.rowcount == 1,
            "Task restoration failed"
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

            connection_a = connection_a.execution_options(
                isolation_level="READ COMMITTED"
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
                            "pid_b": pid_b,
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


def validate_task_concurrency():

    print("=" * 65)
    print("BOSLA - TASK CONCURRENCY VALIDATION")
    print("=" * 65)

    try:

        verify_state(
            PARAMS["activity_a_id"],
            0
        )

        print(
            "[PASS] Initial Test Data Verification"
        )

    except Exception as error:

        print(f"[FAIL] Initial State: {error}")

        return False

    passed = False

    try:

        # Scenario A: Session first

        run_scenario(
            "Scenario A",
            INSERT_SESSION,
            UPDATE_TASK,
            "Task activity conflicts with existing sessions"
        )

        verify_state(
            PARAMS["activity_a_id"],
            1
        )

        verify_session_exists(
            expected_linked=True
        )

        print("[PASS] Scenario A - Data Integrity")


        # Restore task and unlink test session

        reset_test_data()

        verify_state(
            PARAMS["activity_a_id"],
            0
        )

        verify_session_exists(
            expected_linked=False
        )

        print("[PASS] Test Session Unlinked")


        # Use a new ID and non-overlapping timestamps

        PARAMS["session_id"] = str(uuid4())

        PARAMS["session_start"] = (
            "2026-12-08 22:40:56+00"
        )

        PARAMS["session_end"] = (
            "2026-12-08 23:10:56+00"
        )


        # Scenario B: Task modification first

        run_scenario(
            "Scenario B",
            UPDATE_TASK,
            INSERT_SESSION,
            "Session activity does not match task activity"
        )

        verify_state(
            PARAMS["activity_b_id"],
            0
        )

        print("[PASS] Scenario B - Data Integrity")

        passed = True

    except Exception as error:

        print(f"[FAIL] {type(error).__name__}: {error}")

    finally:

        try:

            reset_test_data()

            verify_state(
                PARAMS["activity_a_id"],
                0
            )

            print("[PASS] Original Task Restored")

        except Exception as error:

            print(f"[FAIL] Cleanup: {error}")

            passed = False

    print("=" * 65)

    if passed:

        print("TASK CONCURRENCY VALIDATION: PASSED")

    else:

        print("TASK CONCURRENCY VALIDATION: FAILED")

    print("Permanent Test Data Cleanup: PENDING")

    print("=" * 65)

    return passed


if __name__ == "__main__":

    raise SystemExit(
        0 if validate_task_concurrency() else 1
    )