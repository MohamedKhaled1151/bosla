from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class FocusStartRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    activity_id: UUID
    task_id: UUID | None = None
    plan_item_id: UUID | None = None
    device_id: UUID | None = None

    session_type: Literal[
        "stopwatch",
        "focus",
    ] = "stopwatch"

    target_duration_seconds: int | None = Field(
        default=None,
        gt=0,
        le=86400,
    )

    source_platform: Literal[
        "android",
        "ios",
        "windows",
        "macos",
        "linux",
        "web",
        "wear_os",
        "watchos",
        "unknown",
    ] = "unknown"

    notes: str | None = None


class FocusPauseRequest(BaseModel):

    reason: str | None = Field(
        default=None,
        max_length=100,
    )


class FocusEndRequest(BaseModel):

    status: Literal[
        "completed",
        "cancelled",
    ] = "completed"


class PresenceCreateRequest(BaseModel):

    timeout_seconds: int = Field(
        default=60,
        ge=10,
        le=600,
    )


class PresenceResponseRequest(BaseModel):

    status: Literal[
        "confirmed",
        "denied",
    ]

    response_platform: str | None = Field(
        default=None,
        max_length=20,
    )