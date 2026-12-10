from datetime import datetime
from uuid import UUID

from sqlalchemy import (
    String,
    Boolean,
    SmallInteger,
    DateTime,
    ForeignKey,
    CheckConstraint,
    FetchedValue,
    text,
)
from sqlalchemy.dialects.postgresql import UUID as PG_UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class UserPreferences(Base):

    __tablename__ = "user_preferences"

    __table_args__ = (
        CheckConstraint(
            "theme IN ('light', 'dark', 'system')",
            name="preferences_theme_check"
        ),
        CheckConstraint(
            "week_start_day >= 0 AND week_start_day <= 6",
            name="preferences_week_start_check"
        ),
        {"schema": Base.metadata.schema},
    )

    # Primary & Foreign Key
    user_id: Mapped[UUID] = mapped_column(
        PG_UUID(as_uuid=True),
        ForeignKey(
            f"{Base.metadata.schema}.users.id",
            name="user_preferences_user_fk",
            ondelete="CASCADE"
        ),
        primary_key=True
    )

    # Application Language
    language: Mapped[str] = mapped_column(
        String(10),
        nullable=False,
        server_default=text("'en'")
    )

    # Application Theme
    theme: Mapped[str] = mapped_column(
        String(10),
        nullable=False,
        server_default=text("'system'")
    )

    # User Timezone
    timezone: Mapped[str] = mapped_column(
        String(100),
        nullable=False,
        server_default=text("'UTC'")
    )

    # Notifications
    notifications_enabled: Mapped[bool] = mapped_column(
        Boolean,
        nullable=False,
        server_default=text("true")
    )

    # Calendar Preferences
    week_start_day: Mapped[int] = mapped_column(
        SmallInteger,
        nullable=False,
        server_default=text("6")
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