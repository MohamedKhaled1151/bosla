from sqlalchemy import inspect

from app.core.config import settings
from app.db.session import engine


def inspect_database():
    inspector = inspect(engine)
    schema = settings.DB_SCHEMA

    tables = inspector.get_table_names(schema=schema)
    views = inspector.get_view_names(schema=schema)

    print("=" * 60)
    print("BOSLA DATABASE INSPECTION")
    print("=" * 60)

    print(f"\nDatabase: {settings.DB_NAME}")
    print(f"Schema: {schema}")
    print(f"Total Tables: {len(tables)}")
    print(f"Total Views: {len(views)}")

    for table in sorted(tables):
        print(f"\nTABLE: {table}")
        print("-" * 50)

        columns = inspector.get_columns(
            table,
            schema=schema
        )

        for column in columns:
            print(
                f"{column['name']} | "
                f"{column['type']} | "
                f"Nullable: {column['nullable']}"
            )

        primary_key = inspector.get_pk_constraint(
            table,
            schema=schema
        )

        print(
            f"Primary Key: "
            f"{primary_key['constrained_columns']}"
        )

        foreign_keys = inspector.get_foreign_keys(
            table,
            schema=schema
        )

        for fk in foreign_keys:
            print(
                f"Foreign Key: "
                f"{fk['constrained_columns']} -> "
                f"{fk['referred_table']}."
                f"{fk['referred_columns']}"
            )

    print("\nDATABASE VIEWS")
    print("-" * 50)

    for view in views:
        print(view)

    print("\nInspection completed successfully.")


if __name__ == "__main__":
    inspect_database()