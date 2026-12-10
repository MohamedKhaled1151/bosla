"""Advanced authentication and account security."""

from alembic import op
from sqlalchemy import text


revision = "0002"
down_revision = "0001"
branch_labels = None
depends_on = None


def upgrade():

    connection = op.get_bind()

    current_role = connection.execute(
        text("SELECT current_user")
    ).scalar_one()

    if current_role != "bosla_migrator":
        raise RuntimeError(
            "Migration must run as bosla_migrator."
        )

    op.execute("""
        CREATE TABLE public.auth_challenges (
            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
            user_id UUID NOT NULL,
            purpose VARCHAR(30) NOT NULL,
            secret_hash TEXT NOT NULL,
            expires_at TIMESTAMPTZ NOT NULL,
            consumed_at TIMESTAMPTZ,
            revoked_at TIMESTAMPTZ,
            failed_attempts INTEGER NOT NULL DEFAULT 0,
            max_attempts INTEGER NOT NULL DEFAULT 5,
            created_at TIMESTAMPTZ NOT NULL
                DEFAULT CURRENT_TIMESTAMP,

            CONSTRAINT auth_challenges_user_fk
                FOREIGN KEY (user_id)
                REFERENCES public.users(id)
                ON DELETE CASCADE,

            CONSTRAINT auth_challenges_purpose_check
                CHECK (
                    purpose IN (
                        'email_verification',
                        'password_reset'
                    )
                ),

            CONSTRAINT auth_challenges_expiry_check
                CHECK (expires_at > created_at),

            CONSTRAINT auth_challenges_attempts_check
                CHECK (
                    failed_attempts >= 0
                    AND max_attempts BETWEEN 1 AND 10
                    AND failed_attempts <= max_attempts
                ),

            CONSTRAINT auth_challenges_consumed_check
                CHECK (
                    consumed_at IS NULL
                    OR (
                        consumed_at >= created_at
                        AND consumed_at < expires_at
                        AND failed_attempts < max_attempts
                    )
                ),

            CONSTRAINT auth_challenges_revoked_check
                CHECK (
                    revoked_at IS NULL
                    OR revoked_at >= created_at
                ),

            CONSTRAINT auth_challenges_state_check
                CHECK (
                    consumed_at IS NULL
                    OR revoked_at IS NULL
                )
        );
    """)

    op.execute("""
        CREATE INDEX auth_challenges_user_purpose_idx
        ON public.auth_challenges (
            user_id,
            purpose,
            created_at DESC
        );
    """)

    op.execute("""
        CREATE INDEX auth_challenges_expiry_idx
        ON public.auth_challenges (expires_at);
    """)

    op.execute("""
        CREATE UNIQUE INDEX auth_challenges_one_open_idx
        ON public.auth_challenges (user_id, purpose)
        WHERE consumed_at IS NULL
          AND revoked_at IS NULL;
    """)

    op.execute("""
        CREATE TABLE public.auth_security_events (
            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
            user_id UUID,
            event_type VARCHAR(50) NOT NULL,
            outcome VARCHAR(20) NOT NULL,
            identifier_hash TEXT,
            ip_address INET,
            user_agent VARCHAR(512),
            metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
            created_at TIMESTAMPTZ NOT NULL
                DEFAULT CURRENT_TIMESTAMP,

            CONSTRAINT auth_security_events_user_fk
                FOREIGN KEY (user_id)
                REFERENCES public.users(id)
                ON DELETE SET NULL,

            CONSTRAINT auth_security_events_type_check
                CHECK (
                    event_type IN (
                        'registration',
                        'login',
                        'logout',
                        'email_verification',
                        'otp_request',
                        'otp_verification',
                        'password_reset_request',
                        'password_reset',
                        'password_change',
                        'token_refresh',
                        'token_reuse',
                        'account_suspended',
                        'account_deleted',
                        'rate_limit_exceeded'
                    )
                ),

            CONSTRAINT auth_security_events_outcome_check
                CHECK (
                    outcome IN (
                        'success',
                        'failure',
                        'blocked'
                    )
                ),

            CONSTRAINT auth_security_events_metadata_check
                CHECK (jsonb_typeof(metadata) = 'object')
        );
    """)

    op.execute("""
        CREATE INDEX auth_events_user_date_idx
        ON public.auth_security_events (
            user_id,
            created_at DESC
        );
    """)

    op.execute("""
        CREATE INDEX auth_events_identifier_date_idx
        ON public.auth_security_events (
            identifier_hash,
            event_type,
            created_at DESC
        );
    """)

    op.execute("""
        CREATE INDEX auth_events_ip_date_idx
        ON public.auth_security_events (
            ip_address,
            event_type,
            created_at DESC
        );
    """)

    op.execute("""
        CREATE INDEX auth_events_created_at_idx
        ON public.auth_security_events (created_at);
    """)

    op.execute("""
        REVOKE ALL ON TABLE
            public.auth_challenges,
            public.auth_security_events
        FROM PUBLIC;
    """)

    op.execute("""
        GRANT SELECT, INSERT, UPDATE
        ON TABLE public.auth_challenges
        TO bosla_backend;
    """)

    op.execute("""
        GRANT SELECT, INSERT
        ON TABLE public.auth_security_events
        TO bosla_backend;
    """)

    op.execute("""
        GRANT SELECT, DELETE
        ON TABLE
            public.auth_challenges,
            public.auth_security_events
        TO bosla_maintenance;
    """)

    print("[PASS] Authentication challenges created.")
    print("[PASS] Authentication security events created.")
    print("[PASS] Authentication indexes created.")
    print("[PASS] Authentication permissions applied.")
    print("[PASS] Migration 0002 completed.")


def downgrade():

    raise RuntimeError(
        "Automatic authentication downgrade is disabled "
        "to prevent loss of security records."
    )
