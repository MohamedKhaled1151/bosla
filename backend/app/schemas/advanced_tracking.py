"""Advanced time tracking request schemas."""

from uuid import UUID
from typing import Literal
from datetime import datetime

from pydantic import (
    BaseModel,
    ConfigDict,
    AwareDatetime,
    Field,
    model_validator,
)


class ManualSessionRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    activity_id: UUID
    task_id: UUID | None = None

    started_at: AwareDatetime
    ended_at: AwareDatetime

    notes: str | None = Field(
        default=None,
        max_length=2000,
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

    @model_validator(mode="after")
    def validate_session_times(self):

        if self.ended_at <= self.started_at:
            raise ValueError(
                "Session end must be after its start."
            )

        return self
