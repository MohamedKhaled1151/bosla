from datetime import date
from uuid import UUID
from typing import Literal
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from pydantic import BaseModel, ConfigDict, Field
from pydantic import field_validator


class ProfileUpdate(BaseModel):

    first_name: str | None = Field(
        default=None, max_length=100
    )

    last_name: str | None = Field(
        default=None, max_length=100
    )

    avatar_url: str | None = None
    date_of_birth: date | None = None


class ProfileResponse(ProfileUpdate):

    model_config = ConfigDict(from_attributes=True)

    user_id: UUID
    onboarding_completed: bool


class PreferencesUpdate(BaseModel):

    language: Literal["en", "ar"] = "en"

    theme: Literal[
        "light", "dark", "system"
    ] = "system"

    timezone: str = Field(
        default="UTC", max_length=100
    )

    notifications_enabled: bool = True

    week_start_day: int = Field(
        default=6, ge=0, le=6
    )

    @field_validator("timezone")
    @classmethod
    def validate_timezone(cls, value):

        try:
            ZoneInfo(value)

        except ZoneInfoNotFoundError:
            raise ValueError("Invalid timezone")

        return value


class PreferencesResponse(PreferencesUpdate):

    model_config = ConfigDict(from_attributes=True)

    user_id: UUID


class PlanningPreferencesUpdate(BaseModel):

    preferred_focus_minutes: int = Field(
        default=25, ge=1, le=1440
    )

    preferred_break_minutes: int = Field(
        default=5, ge=0, le=1440
    )

    daily_productive_minutes: int = Field(
        default=240, ge=0, le=1440
    )

    planning_buffer_minutes: int = Field(
        default=30, ge=0, le=1440
    )

    preferred_energy_period: Literal[
        "morning",
        "afternoon",
        "evening",
        "night",
        "flexible",
    ] = "flexible"

    ai_planning_enabled: bool = True
    auto_adaptation_enabled: bool = False


class PlanningPreferencesResponse(
    PlanningPreferencesUpdate
):

    model_config = ConfigDict(from_attributes=True)

    user_id: UUID


class InitialSetupRequest(BaseModel):

    profile: ProfileUpdate

    preferences: PreferencesUpdate

    planning_preferences: PlanningPreferencesUpdate