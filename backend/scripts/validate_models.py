from sqlalchemy import select, func, inspect

import app.models

from app.db.base import Base
from app.db.session import SessionLocal


def validate_models():

    mappers = sorted(
        Base.registry.mappers,
        key=lambda mapper: mapper.local_table.name
    )

    passed = 0
    failed = 0

    print("=" * 65)
    print("BOSLA - ORM VALIDATION")
    print("=" * 65)

    with SessionLocal() as db:

        # Database Tables

        inspector = inspect(db.connection())

        schema = Base.metadata.schema or inspector.default_schema_name

        database_tables = set(
            inspector.get_table_names(schema=schema)
        )

        # ORM Tables

        orm_tables = {
            mapper.local_table.name
            for mapper in mappers
            if (mapper.local_table.schema or schema) == schema
        }

        # Schema Comparison

        missing_models = database_tables - orm_tables

        extra_models = orm_tables - database_tables

        print(f"Database Tables : {len(database_tables)}")
        print(f"ORM Tables      : {len(orm_tables)}")
        print(f"Missing Models  : {len(missing_models)}")
        print(f"Extra Models    : {len(extra_models)}")

        if missing_models:
            print("Missing:", sorted(missing_models))

        if extra_models:
            print("Extra:", sorted(extra_models))

        print("-" * 65)

        # ORM Read Validation

        for mapper in mappers:

            model = mapper.class_
            table_name = mapper.local_table.name

            try:

                count = db.scalar(
                    select(func.count()).select_from(model)
                )

                db.scalars(
                    select(model).limit(1)
                ).first()

                print(
                    f"[PASS] {table_name:<30} Rows: {count}"
                )

                passed += 1

            except Exception as error:

                db.rollback()

                print(f"[FAIL] {table_name}: {error}")

                failed += 1

    # Final Validation

    success = (
        len(database_tables) > 0
        and len(mappers) == len(database_tables)
        and not missing_models
        and not extra_models
        and failed == 0
        and passed == len(mappers)
    )

    print("=" * 65)
    print(f"Total Models : {len(mappers)}")
    print(f"Passed       : {passed}")
    print(f"Failed       : {failed}")

    if success:
        print("ORM READ VALIDATION SUCCESSFUL")
    else:
        print("ORM VALIDATION REQUIRES REVIEW")

    print("=" * 65)

    return success


if __name__ == "__main__":
    raise SystemExit(0 if validate_models() else 1)