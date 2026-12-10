"""Account session security.

Revision ID: 0003
Revises: 0002
"""

from alembic import op


revision = "0003"
down_revision = "0002"
branch_labels = None
depends_on = None


def upgrade():

    op.execute("""
        ALTER TABLE public.users

        ADD COLUMN session_version INTEGER
        NOT NULL DEFAULT 1,

        ADD CONSTRAINT users_session_version_check
        CHECK (session_version >= 1)
    """)


def downgrade():

    raise RuntimeError(
        "Session security migration cannot be downgraded automatically."
    )
