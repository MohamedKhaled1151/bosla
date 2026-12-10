-- Bosla Database Bootstrap
-- Run as postgres on a new database.
-- Required roles must already exist.

BEGIN;

DO $$
BEGIN
    IF current_database() IN (
        'postgres',
        'template0',
        'template1',
        'bosla_db'
    ) THEN
        RAISE EXCEPTION
            'Bootstrap is not allowed on this database';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM information_schema.tables
        WHERE table_schema = 'public'
          AND table_type = 'BASE TABLE'
    ) THEN
        RAISE EXCEPTION
            'Bootstrap requires an empty application schema';
    END IF;
END;
$$;

DO $$
BEGIN
    EXECUTE format(
        'REVOKE ALL ON DATABASE %I FROM PUBLIC',
        current_database()
    );

    EXECUTE format(
        'GRANT CONNECT ON DATABASE %I
         TO bosla_backend, bosla_migration_login',
        current_database()
    );
END;
$$;

REVOKE ALL ON SCHEMA public FROM PUBLIC;

GRANT USAGE, CREATE ON SCHEMA public
TO bosla_migrator;

GRANT USAGE ON SCHEMA public
TO bosla_backend, bosla_maintenance;

CREATE EXTENSION IF NOT EXISTS btree_gist
WITH SCHEMA public;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres
REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

ALTER DEFAULT PRIVILEGES FOR ROLE bosla_migrator
REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

ALTER DEFAULT PRIVILEGES FOR ROLE bosla_migrator
REVOKE ALL ON TABLES FROM PUBLIC;

ALTER DEFAULT PRIVILEGES FOR ROLE bosla_migrator
REVOKE ALL ON SEQUENCES FROM PUBLIC;

COMMIT;
