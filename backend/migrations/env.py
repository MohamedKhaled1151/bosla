import os

from logging.config import fileConfig
from pathlib import Path

from alembic import context
from dotenv import dotenv_values
from sqlalchemy import URL, create_engine, pool, text

config = context.config

if config.config_file_name is not None:
    fileConfig(config.config_file_name)

BASE_DIR = Path(__file__).resolve().parent.parent

environment = {
    **dotenv_values(BASE_DIR / ".env", interpolate=False),
    **os.environ,
}

def get_required_setting(name):

    value = environment.get(name)

    if not value:
        raise RuntimeError(
            f"Missing migration setting: {name}"
        )

    return value

def get_database_url():

    return URL.create(
        drivername="postgresql+psycopg",
        username=get_required_setting(
            "MIGRATION_DB_USER"
        ),
        password=get_required_setting(
            "MIGRATION_DB_PASSWORD"
        ),
        host=get_required_setting(
            "MIGRATION_DB_HOST"
        ),
        port=int(
            get_required_setting("MIGRATION_DB_PORT")
        ),
        database=get_required_setting(
            "MIGRATION_DB_NAME"
        ),
    )

target_metadata = None

def run_migrations_offline():

    raise RuntimeError(
        "Offline migrations are currently disabled."
    )

def run_migrations_online():

    migration_role = get_required_setting(
        "MIGRATION_DB_ROLE"
    )

    if migration_role != "bosla_migrator":
        raise RuntimeError(
            "Invalid migration role."
        )

    database_url = get_database_url()

    if database_url.username != "bosla_migration_login":
        raise RuntimeError(
            "Invalid migration login account."
        )

    connectable = create_engine(
        database_url,
        poolclass=pool.NullPool,
        hide_parameters=True,
    )

    try:

        with connectable.connect() as connection:

            connection.execute(
                text("SET ROLE bosla_migrator")
            )

            connection.execute(
                text(
                    "SET search_path TO pg_catalog, public"
                )
            )

            identity = connection.execute(
                text("""
                    SELECT
                        current_database() AS database_name,
                        session_user AS login_role,
                        current_user AS active_role
                """)
            ).mappings().one()

            if identity["login_role"] != "bosla_migration_login":
                raise RuntimeError(
                    "Unexpected login role."
                )

            if identity["active_role"] != "bosla_migrator":
                raise RuntimeError(
                    "Migration role activation failed."
                )

            print(
                f"[PASS] Database: "
                f"{identity['database_name']}"
            )

            print(
                f"[PASS] Login Role: "
                f"{identity['login_role']}"
            )

            print(
                f"[PASS] Active Role: "
                f"{identity['active_role']}"
            )

            connection.commit()

            context.configure(
                connection=connection,
                target_metadata=target_metadata,
                version_table="alembic_version",
                version_table_schema="public",
                transactional_ddl=True,
            )

            with context.begin_transaction():
                context.run_migrations()

    finally:

        connectable.dispose()

if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()