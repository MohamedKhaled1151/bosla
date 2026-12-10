"""Advanced synchronization request contracts."""

from uuid import UUID
from typing import Literal

from pydantic import (
    BaseModel,
    ConfigDict,
    AwareDatetime,
    Field,
    model_validator,
)


class TaskSyncRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    operation_id: UUID
    device_id: UUID
    task_id: UUID

    client_created_at: AwareDatetime
    base_updated_at: AwareDatetime

    status: Literal[
        "pending",
        "in_progress",
        "completed",
        "cancelled",
    ]


class SessionSyncRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    operation_id: UUID
    device_id: UUID

    client_created_at: AwareDatetime

    action: Literal[
        "start",
        "pause",
        "resume",
        "end",
    ]

    session_id: UUID | None = None
    activity_id: UUID | None = None
    base_updated_at: AwareDatetime | None = None

    session_type: Literal[
        "focus",
        "stopwatch",
    ] = "focus"

    target_duration_seconds: int | None = Field(
        default=None,
        gt=0,
    )

    @model_validator(mode="after")
    def validate_action(self):

        if self.action == "start":

            if self.activity_id is None:
                raise ValueError("Activity is required.")

            if (
                self.session_id is not None
                or self.base_updated_at is not None
            ):
                raise ValueError("Invalid start operation.")

        elif (
            self.session_id is None
            or self.base_updated_at is None
        ):

            raise ValueError(
                "Session ID and base version are required."
            )

        return self
