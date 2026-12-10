from sqlalchemy import text
from sqlalchemy.exc import DBAPIError

from app.db.session import engine


USER_ID = "2a8301b8-7594-4bc3-b6eb-18ba1e7da972"
PLAN_ID = "392ca066-9399-419f-b445-e85c02907e31"

PARAMS = {
    "user_id": USER_ID,
    "plan_id": PLAN_ID,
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
        'Automated Concurrency Test',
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


def configure(connection):

    connection.execute(
        text("SET LOCAL lock_timeout = '3s'")
    )

    connection.execute(
        text("SET LOCAL statement_timeout = '10s'")
    )


def expect_lock_timeout(connection, statement, label):

    try:

        connection.execute(statement, PARAMS)

    except DBAPIError as error:

        sqlstate = getattr(
            error.orig,
            "sqlstate",
            None
        )

        if sqlstate != "55P03":

            raise RuntimeError(
                f"{label}: Unexpected SQLSTATE {sqlstate}"
            ) from error

        print(f"[PASS] {label}")

    else:

        raise RuntimeError(
            f"{label}: Lock protection failed"
        )


def validate_concurrency():

    print("=" * 65)
    print("BOSLA - PLAN CONCURRENCY VALIDATION")
    print("=" * 65)

    try:

        with engine.connect() as connection_a:
            with engine.connect() as connection_b:

                connection_a = connection_a.execution_options(
                    isolation_level="READ COMMITTED"
                )

                connection_b = connection_b.execution_options(
                    isolation_level="READ COMMITTED"
                )

                pid_a = connection_a.scalar(
                    text("SELECT pg_backend_pid()")
                )

                pid_b = connection_b.scalar(
                    text("SELECT pg_backend_pid()")
                )

                print(f"Connection A: {pid_a}")
                print(f"Connection B: {pid_b}")

                if pid_a == pid_b:

                    raise RuntimeError(
                        "Connections are not independent"
                    )

                print("[PASS] Independent Connections")


                # Validate existing test data

                plan = connection_a.execute(
                    text("""
                        SELECT start_date, end_date, timezone
                        FROM public.plans
                        WHERE id = :plan_id
                          AND user_id = :user_id
                    """),
                    PARAMS
                ).mappings().one()

                item_count = connection_a.scalar(
                    text("""
                        SELECT COUNT(*)
                        FROM public.plan_items
                        WHERE plan_id = :plan_id
                    """),
                    PARAMS
                )

                if (
                    str(plan["start_date"]) != "2026-12-09"
                    or str(plan["end_date"]) != "2026-12-11"
                    or plan["timezone"] != "UTC"
                    or item_count != 0
                ):

                    raise RuntimeError(
                        "Unexpected test data state"
                    )

                connection_a.rollback()
                connection_b.rollback()

                print("[PASS] Test Data Verification")


                # SCENARIO A
                # Insert item first, then shorten plan

                try:

                    configure(connection_a)
                    configure(connection_b)

                    connection_a.execute(
                        INSERT_ITEM,
                        PARAMS
                    )

                    print("[PASS] Scenario A - Item Inserted")

                    expect_lock_timeout(
                        connection_b,
                        SHORTEN_PLAN,
                        "Scenario A - Plan Update Blocked"
                    )

                finally:

                    connection_b.rollback()
                    connection_a.rollback()


                # SCENARIO B
                # Shorten plan first, then insert item

                try:

                    configure(connection_a)
                    configure(connection_b)

                    result = connection_a.execute(
                        SHORTEN_PLAN,
                        PARAMS
                    )

                    if result.rowcount != 1:

                        raise RuntimeError(
                            "Test plan update failed"
                        )

                    print("[PASS] Scenario B - Plan Updated")

                    expect_lock_timeout(
                        connection_b,
                        INSERT_ITEM,
                        "Scenario B - Item Insertion Blocked"
                    )

                finally:

                    connection_b.rollback()
                    connection_a.rollback()


                # FINAL INTEGRITY VERIFICATION

                end_date = connection_a.scalar(
                    text("""
                        SELECT end_date
                        FROM public.plans
                        WHERE id = :plan_id
                          AND user_id = :user_id
                    """),
                    PARAMS
                )

                remaining_items = connection_a.scalar(
                    text("""
                        SELECT COUNT(*)
                        FROM public.plan_items
                        WHERE plan_id = :plan_id
                    """),
                    PARAMS
                )

                if str(end_date) != "2026-12-11":

                    raise RuntimeError(
                        "Original plan was modified"
                    )

                if remaining_items != 0:

                    raise RuntimeError(
                        "Unexpected test items remain"
                    )

                print("[PASS] Original Plan Preservation")
                print("[PASS] Transaction Rollback")
                print("[PASS] No Temporary Items Remain")

        print("=" * 65)
        print("PLAN CONCURRENCY LOCK TEST: PASSED")
        print("=" * 65)

        return True

    except Exception as error:

        print(f"[FAIL] {type(error).__name__}: {error}")

        return False


if __name__ == "__main__":

    raise SystemExit(
        0 if validate_concurrency() else 1
    )