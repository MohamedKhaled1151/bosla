"""Email verification API schemas."""

from pydantic import (
    BaseModel,
    EmailStr,
    Field,
    ConfigDict,
    field_validator,
)


class VerificationRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    email: EmailStr

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value):

        return str(value).strip().lower()


class VerifyEmailRequest(VerificationRequest):

    otp: str = Field(
        min_length=6,
        max_length=6,
        pattern=r"^[0-9]{6}$",
    )


class VerificationResponse(BaseModel):

    message: str


class VerifyEmailResponse(BaseModel):

    verified: bool

    message: str
