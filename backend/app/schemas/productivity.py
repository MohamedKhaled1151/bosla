from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class CategoryCreate(BaseModel):

    model_config = ConfigDict(
        extra="forbid",
        str_strip_whitespace=True,
    )

    name: str = Field(min_length=1, max_length=100)
    description: str | None = None

    color: str = Field(
        default="#64748B",
        pattern=r"^#[0-9A-Fa-f]{6}$",
    )

    icon: str | None = Field(
        default=None, max_length=100
    )


class CategoryUpdate(CategoryCreate):

    name: str = Field(
        default="", max_length=100
    )

    is_archived: bool = False


class ActivityCreate(CategoryCreate):

    name: str = Field(
        min_length=1, max_length=150
    )

    category_id: UUID | None = None


class ActivityUpdate(ActivityCreate):

    name: str = Field(
        default="", max_length=150
    )

    is_archived: bool = False


class GoalCreate(BaseModel):

    model_config = ConfigDict(
        extra="forbid",
        str_strip_whitespace=True,
    )

    title: str = Field(
        min_length=1, max_length=200
    )

    description: str | None = None

    priority: Literal[
        "low", "medium", "high"
    ] = "medium"

    target_date: date | None = None


class GoalUpdate(GoalCreate):

    title: str = Field(
        default="", max_length=200
    )

    status: Literal[
        "active",
        "paused",
        "completed",
        "cancelled",
    ] = "active"


class TaskCreate(BaseModel):

    model_config = ConfigDict(
        extra="forbid",
        str_strip_whitespace=True,
    )

    title: str = Field(
        min_length=1, max_length=200
    )

    description: str | None = None

    goal_id: UUID | None = None
    activity_id: UUID | None = None

    priority: Literal[
        "low", "medium", "high"
    ] = "medium"

    estimated_duration_seconds: int | None = Field(
        default=None, gt=0
    )

    due_at: datetime | None = None


class TaskUpdate(TaskCreate):

    title: str = Field(
        default="", max_length=200
    )

    status: Literal[
        "pending",
        "in_progress",
        "completed",
        "cancelled",
    ] = "pending"


class EntityResponse(BaseModel):

    model_config = ConfigDict(from_attributes=True)

    id: UUID
    user_id: UUID
    created_at: datetime
    updated_at: datetime


class CategoryResponse(
    CategoryCreate, EntityResponse
):

    is_archived: bool


class ActivityResponse(
    ActivityCreate, EntityResponse
):

    is_archived: bool


class GoalResponse(
    GoalCreate, EntityResponse
):

    status: str
    completed_at: datetime | None


class TaskResponse(
    TaskCreate, EntityResponse
):

    status: str
    completed_at: datetime | None