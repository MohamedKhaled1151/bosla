"""Initial Bosla database baseline."""

import re
from pathlib import Path

from alembic import op
from sqlalchemy import text


revision = "0001"
down_revision = None
branch_labels = None
depends_on = None


# ==================================================
# SQL Files
# ==================================================

SQL_DIRECTORY = (
    Path(__file__).resolve().parent.parent / "sql"
)

SQL_FILE = (
    SQL_DIRECTORY / "001_baseline_schema.sql"
)

PERMISSIONS_FILE = (
    SQL_DIRECTORY / "002_baseline_permissions.sql"
)


# ==================================================
# SQL File Loader
# ==================================================

def load_sql_file(file_path):

    if not file_path.is_file():

        raise FileNotFoundError(
            f"SQL file not found: {file_path}"
        )

    sql = file_path.read_text(
        encoding="utf-8-sig"
    )

    if not sql.strip():

        raise RuntimeError(
            f"SQL file is empty: {file_path}"
        )

    return sql


# ==================================================
# Baseline SQL Preparation
# ==================================================

def load_baseline_sql():

    sql = load_sql_file(SQL_FILE)

    sql = re.sub(
        r"^\\(?:un)?restrict[ \t]+[A-Za-z0-9]+[ \t]*$",
        "",
        sql,
        flags=re.MULTILINE,
    )

    sql = sql.replace(
        "CREATE EXTENSION IF NOT EXISTS "
        "btree_gist WITH SCHEMA public;",
        "",
        1,
    )

    sql = sql.replace(
        "COMMENT ON EXTENSION btree_gist IS "
        "'support for indexing common datatypes in GiST';",
        "",
        1,
    )

    if not sql.strip():

        raise RuntimeError(
            "Prepared baseline SQL is empty."
        )

    return sql


# ==================================================
# SQL Execution
# ==================================================

def execute_sql(connection, sql):

    driver_connection = (
        connection.connection.driver_connection
    )

    with driver_connection.cursor() as cursor:

        cursor.execute(
            sql,
            prepare=False,
        )

        while cursor.nextset():
            pass


# ==================================================
# Migration Upgrade
# ==================================================

def upgrade():

    connection = op.get_bind()

    # 01. Verify database identity

    database_name = connection.execute(
        text("SELECT current_database()")
    ).scalar_one()

    allowed_databases = {
        "bosla_migration_test",
        "bosla_migration_final_test",
    }

    if database_name not in allowed_databases:

        raise RuntimeError(
            "Baseline execution is restricted "
            "to approved migration test databases."
        )

    # 02. Verify migration role

    current_role = connection.execute(
        text("SELECT current_user")
    ).scalar_one()

    if current_role != "bosla_migrator":

        raise RuntimeError(
            "Baseline must run as bosla_migrator."
        )

    # 03. Verify empty application schema

    existing_tables = connection.execute(
        text("""
            SELECT COUNT(*)

            FROM information_schema.tables

            WHERE table_schema = 'public'
              AND table_type = 'BASE TABLE'
              AND table_name <> 'alembic_version'
        """)
    ).scalar_one()

    if existing_tables != 0:

        raise RuntimeError(
            "Baseline requires an empty application schema."
        )

    # 04. Verify required extension

    extension_exists = connection.execute(
        text("""
            SELECT EXISTS (

                SELECT 1

                FROM pg_extension e

                JOIN pg_namespace n
                    ON n.oid = e.extnamespace

                WHERE e.extname = 'btree_gist'
                  AND n.nspname = 'public'
            )
        """)
    ).scalar_one()

    if not extension_exists:

        raise RuntimeError(
            "Required extension btree_gist is missing."
        )

    # 05. Load both SQL files

    baseline_sql = load_baseline_sql()

    permissions_sql = load_sql_file(
        PERMISSIONS_FILE
    )

    # 06. Execute database schema

    execute_sql(
        connection,
        baseline_sql,
    )

    connection.execute(
        text("SET search_path TO pg_catalog, public")
    )

    connection.execute(
        text("SET check_function_bodies TO on")
    )

    print(
        "[PASS] Bosla baseline schema executed."
    )

    # 07. Apply database permissions

    execute_sql(
        connection,
        permissions_sql,
    )

    print(
        "[PASS] Bosla baseline permissions applied."
    )

    # 08. Verify application tables

    application_tables = connection.execute(
        text("""
            SELECT COUNT(*)

            FROM information_schema.tables

            WHERE table_schema = 'public'
              AND table_type = 'BASE TABLE'
              AND table_name <> 'alembic_version'
        """)
    ).scalar_one()

    if application_tables != 24:

        raise RuntimeError(
            f"Expected 24 application tables, "
            f"found {application_tables}."
        )

    print(
        "[PASS] All 24 application tables verified."
    )

    print(
        "[PASS] Bosla baseline migration completed."
    )


# ==================================================
# Migration Downgrade
# ==================================================

def downgrade():

    raise RuntimeError(
        "Automatic baseline downgrade is disabled. "
        "Use the approved backup and restore procedure."
    )