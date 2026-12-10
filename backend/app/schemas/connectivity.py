from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    AwareDatetime,
)


class ConnectivitySchema(BaseModel):

    model_config = ConfigDict(
        extra="forbid",
        str_strip_whitespace=True,
    )


class DeviceRegisterRequest(ConnectivitySchema):

    device_identifier: str = Field(
        min_length=1,
        max_length=255,
    )

    device_name: str | None = Field(
        default=None,
        max_length=150,
    )

    platform: Literal[
        "android",
        "ios",
        "windows",
        "macos",
        "linux",
        "web",
        "wear_os",
        "watchos",
    ]

    os_version: str | None = Field(
        default=None,
        max_length=50,
    )

    app_version: str | None = Field(
        default=None,
        max_length=50,
    )

    push_token: str | None = None


class DeviceUpdateRequest(ConnectivitySchema):

    device_name: str | None = Field(
        default=None,
        max_length=150,
    )

    os_version: str | None = Field(
        default=None,
        max_length=50,
    )

    app_version: str | None = Field(
        default=None,
        max_length=50,
    )

    push_token: str | None = None


class SyncOperationRequest(ConnectivitySchema):

    device_id: UUID
    operation_id: UUID

    entity_type: Literal[
        "category",
        "activity",
        "goal",
        "task",
        "session",
        "plan",
        "plan_item",
        "routine",
    ]

    entity_id: UUID | None = None

    operation_type: Literal[
        "create",
        "update",
        "delete",
    ]

    client_created_at: AwareDatetime