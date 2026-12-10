from sqlalchemy import inspect, text

import app.models

from app.db.base import Base
from app.db.session import engine
from app.core.config import settings


def validate_triggers_defaults():

    inspector = inspect(engine)
    schema = settings.DB_SCHEMA

    total_defaults = 0
    default_mismatches = []
    disabled_triggers = []
    replica_only_triggers = []

    print("=" * 70)
    print("BOSLA - TRIGGERS & SERVER DEFAULTS")
    print("=" * 70)

    model_tables = {
        mapper.local_table.name: mapper.local_table
        for mapper in Base.registry.mappers
    }

    database_tables = set(
        inspector.get_table_names(schema=schema)
    )

    database_tables.discard("alembic_version")

    missing_models = database_tables - set(model_tables)

    extra_models = set(model_tables) - database_tables

    common_tables = database_tables & set(model_tables)

    print("\nSERVER DEFAULTS")
    print("-" * 70)

    for table_name in sorted(common_tables):

        table = model_tables[table_name]

        columns = inspector.get_columns(
            table_name,
            schema=schema
        )

        for column in columns:

            column_name = column["name"]

            database_default = column.get("default")

            model_column = table.columns.get(column_name)

            has_database_default = (
                database_default is not None
                or column.get("identity") is not None
                or column.get("computed") is not None
            )

            has_model_default = (
                model_column is not None
                and model_column.server_default is not None
            )

            if has_database_default:

                total_defaults += 1

                print(
                    f"{table_name}.{column_name}: "
                    f"{database_default}"
                )

            if has_database_default and not has_model_default:

                default_mismatches.append(
                    f"{table_name}.{column_name}: "
                    "Missing ORM default"
                )

            elif has_model_default and not has_database_default:

                default_mismatches.append(
                    f"{table_name}.{column_name}: "
                    "Missing database default"
                )

    print("\nDATABASE TRIGGERS")
    print("-" * 70)

    query = text("""
        SELECT
            c.relname AS table_name,
            t.tgname AS trigger_name,
            t.tgenabled AS enabled_state,
            pg_get_triggerdef(t.oid) AS definition
        FROM pg_trigger t
        JOIN pg_class c
            ON t.tgrelid = c.oid
        JOIN pg_namespace n
            ON c.relnamespace = n.oid
        WHERE n.nspname = :schema
          AND NOT t.tgisinternal
        ORDER BY c.relname, t.tgname
    """)

    with engine.connect() as connection:

        triggers = connection.execute(
            query,
            {"schema": schema}
        ).mappings().all()

    for trigger in triggers:

        trigger_name = (
            f"{trigger['table_name']}."
            f"{trigger['trigger_name']}"
        )

        print(
            f"{trigger_name} | "
            f"State: {trigger['enabled_state']}"
        )

        print(f"  {trigger['definition']}")

        if trigger["enabled_state"] == "D":

            disabled_triggers.append(trigger_name)

        elif trigger["enabled_state"] == "R":

            replica_only_triggers.append(trigger_name)

    total_issues = (
        len(missing_models)
        + len(extra_models)
        + len(default_mismatches)
        + len(disabled_triggers)
        + len(replica_only_triggers)
    )

    print("\n" + "=" * 70)
    print("VALIDATION SUMMARY")
    print("=" * 70)

    print(f"Database Tables       : {len(database_tables)}")
    print(f"ORM Tables            : {len(model_tables)}")
    print(f"Server Defaults       : {total_defaults}")
    print(f"Database Triggers     : {len(triggers)}")
    print(f"Disabled Triggers     : {len(disabled_triggers)}")
    print(f"Replica-only Triggers : {len(replica_only_triggers)}")
    print(f"Default Mismatches    : {len(default_mismatches)}")
    print(f"Missing Models        : {len(missing_models)}")
    print(f"Extra Models          : {len(extra_models)}")
    print(f"Total Issues          : {total_issues}")

    for table_name in sorted(missing_models):

        print(f"[FAIL] Missing model: {table_name}")

    for table_name in sorted(extra_models):

        print(f"[FAIL] Extra model: {table_name}")

    for mismatch in default_mismatches:

        print(f"[FAIL] {mismatch}")

    for trigger in disabled_triggers:

        print(f"[FAIL] Disabled trigger: {trigger}")

    for trigger in replica_only_triggers:

        print(f"[FAIL] Replica-only trigger: {trigger}")

    print("=" * 70)

    if total_issues == 0:

        print("TRIGGERS & DEFAULTS METADATA VALIDATION: PASSED")

        return 0

    print("TRIGGERS & DEFAULTS METADATA VALIDATION: FAILED")

    return 1


if __name__ == "__main__":

    raise SystemExit(validate_triggers_defaults())