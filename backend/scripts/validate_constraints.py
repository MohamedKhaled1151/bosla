from sqlalchemy import inspect, text

import app.models

from app.db.base import Base
from app.db.session import engine
from app.core.config import settings


def validate_constraints():

    inspector = inspect(engine)
    schema = settings.DB_SCHEMA

    ignored_tables = {"alembic_version"}

    database_tables = set(
        inspector.get_table_names(schema=schema)
    ) - ignored_tables

    mappers = sorted(
        Base.registry.mappers,
        key=lambda mapper: mapper.local_table.name
    )

    orm_tables = {
        mapper.local_table.name
        for mapper in mappers
        if (mapper.local_table.schema or schema) == schema
    }

    total_tables = 0
    total_primary_keys = 0
    total_foreign_keys = 0
    total_unique_constraints = 0
    total_check_constraints = 0
    total_indexes = 0

    issues = []

    print("=" * 70)
    print("BOSLA - DATABASE CONSTRAINTS VALIDATION")
    print("=" * 70)

    # Schema Coverage

    missing_models = database_tables - orm_tables
    extra_models = orm_tables - database_tables

    for table_name in sorted(missing_models):
        issues.append(
            f"{table_name}: Missing ORM model"
        )

    for table_name in sorted(extra_models):
        issues.append(
            f"{table_name}: Missing database table"
        )

    # Primary and Foreign Keys

    for mapper in mappers:

        table = mapper.local_table
        table_name = table.name

        if table_name not in database_tables:
            continue

        primary_key = inspector.get_pk_constraint(
            table_name, schema=schema
        )

        foreign_keys = inspector.get_foreign_keys(
            table_name, schema=schema
        )

        unique_constraints = inspector.get_unique_constraints(
            table_name, schema=schema
        )

        check_constraints = inspector.get_check_constraints(
            table_name, schema=schema
        )

        indexes = inspector.get_indexes(
            table_name, schema=schema
        )

        database_pk = set(
            primary_key.get("constrained_columns") or []
        )

        model_pk = {
            column.name for column in mapper.primary_key
        }

        if not database_pk:

            issues.append(
                f"{table_name}: Missing primary key"
            )

        elif database_pk != model_pk:

            issues.append(
                f"{table_name}: Primary key mismatch"
            )

        database_fks = {
            (
                tuple(fk["constrained_columns"]),
                fk.get("referred_schema") or schema,
                fk["referred_table"],
                tuple(fk["referred_columns"])
            )
            for fk in foreign_keys
        }

        model_fks = {
            (
                tuple(
                    element.parent.name
                    for element in fk.elements
                ),
                fk.referred_table.schema or schema,
                fk.referred_table.name,
                tuple(
                    element.column.name
                    for element in fk.elements
                )
            )
            for fk in table.foreign_key_constraints
        }

        if database_fks != model_fks:

            issues.append(
                f"{table_name}: Foreign key mismatch"
            )

        total_tables += 1
        total_primary_keys += int(bool(database_pk))
        total_foreign_keys += len(foreign_keys)
        total_unique_constraints += len(unique_constraints)
        total_check_constraints += len(check_constraints)
        total_indexes += len(indexes)

        print(f"\nTABLE: {table_name}")
        print(f"  Primary Key : {sorted(database_pk)}")
        print(f"  Foreign Keys: {len(foreign_keys)}")
        print(f"  Unique      : {len(unique_constraints)}")
        print(f"  Checks      : {len(check_constraints)}")
        print(f"  Indexes     : {len(indexes)}")

        for fk in foreign_keys:

            print(
                f"    FK: {fk['constrained_columns']} "
                f"-> {fk['referred_table']}"
                f"{fk['referred_columns']}"
            )

    # PostgreSQL Constraint and Index Health

    with engine.connect() as connection:

        invalid_constraints = connection.execute(
            text("""
                SELECT
                    tbl.relname AS table_name,
                    con.conname AS constraint_name
                FROM pg_constraint con
                JOIN pg_class tbl
                    ON tbl.oid = con.conrelid
                JOIN pg_namespace ns
                    ON ns.oid = tbl.relnamespace
                WHERE ns.nspname = :schema
                  AND NOT con.convalidated
            """),
            {"schema": schema}
        ).mappings().all()

        for constraint in invalid_constraints:

            issues.append(
                f"{constraint['table_name']}: "
                f"Unvalidated constraint "
                f"{constraint['constraint_name']}"
            )

        invalid_indexes = connection.execute(
            text("""
                SELECT
                    tbl.relname AS table_name,
                    idx.relname AS index_name
                FROM pg_index ind
                JOIN pg_class tbl
                    ON tbl.oid = ind.indrelid
                JOIN pg_class idx
                    ON idx.oid = ind.indexrelid
                JOIN pg_namespace ns
                    ON ns.oid = tbl.relnamespace
                WHERE ns.nspname = :schema
                  AND (
                      NOT ind.indisvalid
                      OR NOT ind.indisready
                      OR NOT ind.indislive
                  )
            """),
            {"schema": schema}
        ).mappings().all()

        for index in invalid_indexes:

            issues.append(
                f"{index['table_name']}: "
                f"Invalid index "
                f"{index['index_name']}"
            )

    # Validation Summary

    print("\n" + "=" * 70)
    print("VALIDATION SUMMARY")
    print("=" * 70)

    print(f"Database Tables    : {len(database_tables)}")
    print(f"ORM Tables         : {len(orm_tables)}")
    print(f"Total Tables       : {total_tables}")
    print(f"Primary Keys       : {total_primary_keys}")
    print(f"Foreign Keys       : {total_foreign_keys}")
    print(f"Unique Constraints : {total_unique_constraints}")
    print(f"Check Constraints  : {total_check_constraints}")
    print(f"Indexes            : {total_indexes}")
    print(f"Missing Models     : {len(missing_models)}")
    print(f"Extra Models       : {len(extra_models)}")
    print(f"Invalid Constraints: {len(invalid_constraints)}")
    print(f"Invalid Indexes    : {len(invalid_indexes)}")
    print(f"Issues             : {len(issues)}")

    for issue in issues:
        print(f"[FAIL] {issue}")

    success = (
        len(database_tables) > 0
        and len(mappers) == len(database_tables)
        and total_tables == len(database_tables)
        and total_primary_keys == total_tables
        and not issues
    )

    if success:
        print("CONSTRAINTS VALIDATION SUCCESSFUL")
    else:
        print("CONSTRAINTS REQUIRE REVIEW")

    print("=" * 70)

    return success


if __name__ == "__main__":
    raise SystemExit(0 if validate_constraints() else 1)