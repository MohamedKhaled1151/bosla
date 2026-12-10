"""Multi-device synchronization payloads.

Revision ID: 0004
Revises: 0003
"""

from alembic import op


revision = "0004"
down_revision = "0003"
branch_labels = None
depends_on = None


def upgrade():

    op.execute("""
        ALTER TABLE public.sync_operations

        ADD COLUMN payload JSONB
            NOT NULL DEFAULT '{}'::jsonb,

        ADD COLUMN result JSONB,

        ADD COLUMN base_updated_at TIMESTAMPTZ,

        ADD CONSTRAINT sync_payload_object_check
            CHECK (jsonb_typeof(payload) = 'object'),

        ADD CONSTRAINT sync_result_object_check
            CHECK (
                result IS NULL
                OR jsonb_typeof(result) = 'object'
            )
    """)


def downgrade():

    raise RuntimeError(
        "Synchronization migration cannot be downgraded automatically."
    )
