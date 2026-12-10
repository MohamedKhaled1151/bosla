from concurrent.futures import ThreadPoolExecutor
from queue import Queue
from time import monotonic, sleep

from sqlalchemy import text
from sqlalchemy.exc import DBAPIError

from app.db.session import engine


PARAMS = {
    "user_id": "2a8301b8-7594-4bc3-b6eb-18ba1e7da972",
    "plan_id": "392ca066-9399-419f-b445-e85c02907e31",
}


INSERT_ITEM = text("""
    INSERT INTO public.plan_items (
        user_id,
        plan_id,
        title,
        scheduled_start,
        scheduled_end
    )
    VALUES (
        :user_id,
        :plan_id,
        'Concurrent Commit Test',
        '2026-12-11 09:00:00+00',
        '2026-12-11 10:00:00+00'
    )
""")


SHORTEN_PLAN = text("""
    UPDATE public.plans
    SET end_date = DATE '2026-12-10'
    WHERE id = :plan_id
      AND user_id = :user_id
""")


RESTORE_PLAN = text("""
    UPDATE public.plans
    SET end_date = DATE '2026-12-11'
    WHERE id = :plan_id
      AND user_id = :user_id
""")


DELETE_TEST_ITEMS = text("""
    DELETE FROM public.plan_items
    WHERE plan_id = :plan_id
      AND user_id = :user_id
      AND title = 'Concurrent Commit Test'
""")


def configure(connection):

    connection.execute(
        text("SET LOCAL lock_timeout = '15s'")
    )

    connection.execute(
        text("SET LOCAL statement_timeout = '20s'")
    )

    role = connection.scalar(
        text("SELECT current_user")
    )

    if role != "bosla_backend":

        raise RuntimeError("Unexpected database role")


def verify_state(expected_date, expected_items):

    with engine.connect() as connection:

        plan = connection.execute(
            text("""
                SELECT start_date, end_date, timezone
                FROM public.plans
                WHERE id = :plan_id
                  AND user_id = :user_id
            """),
            PARAMS
        ).mappings().one()

        item_count = connection.scalar(
            text("""
                SELECT COUNT(*)
                FROM public.plan_items
                WHERE plan_id = :plan_id
            """),
            PARAMS
        )

        if (
            str(plan["start_date"]) != "2026-12-09"
            or str(plan["end_date"]) != expected_date
            or plan["timezone"] != "UTC"
            or item_count != expected_items
        ):

            raise RuntimeError(
                "Unexpected plan integrity state"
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

            connection.rollback()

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

                if result.rowcount != 1:

                    raise RuntimeError(
                        "Initial operation failed"
                    )

                print(f"[PASS] {label} - First Operation")

                future = executor.submit(
                    concurrent_operation,
                    second_statement,
                    ready
                )

                pid_b = ready.get(timeout=5)

                if pid_a == pid_b:

                    raise RuntimeError(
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

                if not blocked:

                    raise RuntimeError(
                        "Concurrent operation was not blocked"
                    )

                print(f"[PASS] {label} - Lock Verified")

                connection_a.commit()

                print(f"[PASS] {label} - First Commit")

                sqlstate, message = future.result(
                    timeout=20
                )

                if (
                    sqlstate != "P0001"
                    or message != expected_message
                ):

                    raise RuntimeError(
                        f"Unexpected result: "
                        f"{sqlstate} - {message}"
                    )

                print(
                    f"[PASS] {label} - "
                    "Conflict Rejected After Commit"
                )

            finally:

                connection_a.rollback()


def reset_test_data():

    with engine.begin() as connection:

        configure(connection)

        connection.execute(
            DELETE_TEST_ITEMS,
            PARAMS
        )

        connection.execute(
            RESTORE_PLAN,
            PARAMS
        )


def validate_concurrent_commit():

    print("=" * 65)
    print("BOSLA - CONCURRENT COMMIT VALIDATION")
    print("=" * 65)

    try:

        verify_state("2026-12-11", 0)

        print("[PASS] Initial Test Data Verification")

    except Exception as error:

        print(f"[FAIL] Initial State: {error}")

        return False

    passed = False

    try:

        # SCENARIO A: Insert first

        run_scenario(
            "Scenario A",
            INSERT_ITEM,
            SHORTEN_PLAN,
            "Plan boundaries conflict with existing plan items"
        )

        verify_state("2026-12-11", 1)

        print("[PASS] Scenario A - Data Integrity")

        reset_test_data()

        verify_state("2026-12-11", 0)


        # SCENARIO B: Update first

        run_scenario(
            "Scenario B",
            SHORTEN_PLAN,
            INSERT_ITEM,
            "Plan item is outside the plan date range"
        )

        verify_state("2026-12-10", 0)

        print("[PASS] Scenario B - Data Integrity")

        passed = True

    except Exception as error:

        print(f"[FAIL] {type(error).__name__}: {error}")

    finally:

        try:

            reset_test_data()

            verify_state("2026-12-11", 0)

            print("[PASS] Original Plan Restored")
            print("[PASS] Temporary Items Cleanup")

        except Exception as error:

            print(f"[FAIL] Cleanup: {error}")

            passed = False

    print("=" * 65)

    if passed:

        print("CONCURRENT COMMIT VALIDATION: PASSED")

    else:

        print("CONCURRENT COMMIT VALIDATION: FAILED")

    print("=" * 65)

    return passed


if __name__ == "__main__":

    raise SystemExit(
        0 if validate_concurrent_commit() else 1
    )