from datetime import date, time
from typing import Literal
from uuid import UUID
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    AwareDatetime,
    field_validator,
)


class PlannerSchema(BaseModel):

    model_config = ConfigDict(
        extra="forbid",
        str_strip_whitespace=True,
    )


class PlanCreate(PlannerSchema):

    title: str = Field(min_length=1, max_length=200)
    description: str | None = None

    plan_type: Literal[
        "daily", "weekly", "monthly", "custom"
    ] = "daily"

    start_date: date
    end_date: date

    timezone: str = Field(
        default="UTC", max_length=100
    )

    @field_validator("timezone")
    @classmethod
    def validate_timezone(cls, value):

        try:
            ZoneInfo(value)
        except (ZoneInfoNotFoundError, ValueError):
            raise ValueError("Invalid timezone")

        return value


class PlanUpdate(PlanCreate):

    title: str = Field(
        default="", max_length=200
    )

    start_date: date = Field(
        default_factory=date.today
    )

    end_date: date = Field(
        default_factory=date.today
    )

    status: Literal[
        "draft",
        "active",
        "completed",
        "cancelled",
    ] = "draft"


class PlanItemCreate(PlannerSchema):

    plan_id: UUID

    activity_id: UUID | None = None
    task_id: UUID | None = None

    title: str = Field(
        min_length=1, max_length=200
    )

    description: str | None = None

    item_type: Literal[
        "activity", "task", "event", "break"
    ] = "activity"

    scheduled_start: AwareDatetime
    scheduled_end: AwareDatetime

    priority: Literal[
        "low", "medium", "high"
    ] = "medium"

    is_fixed: bool = False


class PlanItemUpdate(PlannerSchema):

    activity_id: UUID | None = None
    task_id: UUID | None = None

    title: str | None = Field(
        default=None, min_length=1, max_length=200
    )

    description: str | None = None

    item_type: Literal[
        "activity", "task", "event", "break"
    ] | None = None

    scheduled_start: AwareDatetime | None = None
    scheduled_end: AwareDatetime | None = None

    priority: Literal[
        "low", "medium", "high"
    ] | None = None

    status: Literal[
        "scheduled",
        "in_progress",
        "completed",
        "skipped",
        "cancelled",
    ] | None = None

    is_fixed: bool | None = None


class RoutineCreate(PlannerSchema):

    activity_id: UUID | None = None

    title: str = Field(
        min_length=1, max_length=150
    )

    routine_type: Literal[
        "sleep",
        "work",
        "study",
        "exercise",
        "meal",
        "personal",
        "other",
    ]

    day_of_week: int = Field(ge=0, le=6)

    start_time: time
    end_time: time

    crosses_midnight: bool = False
    is_fixed: bool = True


class RoutineUpdate(PlannerSchema):

    activity_id: UUID | None = None

    title: str | None = Field(
        default=None, min_length=1, max_length=150
    )

    routine_type: Literal[
        "sleep",
        "work",
        "study",
        "exercise",
        "meal",
        "personal",
        "other",
    ] | None = None

    day_of_week: int | None = Field(
        default=None, ge=0, le=6
    )

    start_time: time | None = None
    end_time: time | None = None

    crosses_midnight: bool | None = None
    is_fixed: bool | None = None
    is_active: bool | None = None
    