from datetime import datetime
from uuid import UUID

from sqlalchemy import (
    String,
    Text,
    DateTime,
    CheckConstraint,
    FetchedValue,
    text,
)
from sqlalchemy.dialects.postgresql import UUID as PG_UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class User(Base):

    __tablename__ = "users"

    __table_args__ = (
        CheckConstraint(
            "status IN ('active', 'pending', 'suspended', 'deleted')",
            name="users_status_check"
        ),
        {"schema": Base.metadata.schema},
    )

    # Primary Key
    id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        primary_key=True,
        server_default=text("gen_random_uuid()")
    )

    # Authentication
    email: Mapped[str] = mapped_column(
        String(255),
        nullable=False
    )

    password_hash: Mapped[str | None] = mapped_column(
        Text,
        nullable=True
    )

    # Account Status
    status: Mapped[str] = mapped_column(
        String(20),
        nullable=False,
        server_default=text("'pending'")
    )

    # Session Security

    session_version: Mapped[int] = mapped_column(
        nullable=False,
        server_default=text("1")
    )

    # Account Verification
    email_verified_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )

    last_login_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )

    # Timestamps
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=text("CURRENT_TIMESTAMP")
    )

    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
        server_default=text("CURRENT_TIMESTAMP"),
        server_onupdate=FetchedValue()
    )

    # Soft Delete
    deleted_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True
    )