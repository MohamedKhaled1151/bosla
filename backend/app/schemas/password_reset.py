"""Password recovery and password management schemas."""

from pydantic import (
    BaseModel,
    EmailStr,
    Field,
    ConfigDict,
    field_validator,
)


class ForgotPasswordRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    email: EmailStr

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value):
        return str(value).strip().lower()


class ResetPasswordRequest(ForgotPasswordRequest):

    otp: str = Field(
        min_length=6,
        max_length=6,
        pattern=r"^[0-9]{6}$",
    )

    new_password: str = Field(
        min_length=15,
        max_length=128,
    )


class ChangePasswordRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    current_password: str = Field(
        min_length=1,
        max_length=128,
    )

    new_password: str = Field(
        min_length=15,
        max_length=128,
    )


class PasswordActionResponse(BaseModel):

    message: str
