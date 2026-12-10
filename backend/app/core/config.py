from pathlib import Path

from pydantic import SecretStr, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict
from sqlalchemy import URL


BASE_DIR = Path(__file__).resolve().parents[2]


class Settings(BaseSettings):

    # Application Configuration

    APP_NAME: str = "Bosla API"
    APP_VERSION: str = "1.0.0"
    APP_ENV: str = "development"
    API_V1_PREFIX: str = "/api/v1"

    # Database Configuration

    DB_HOST: str
    DB_PORT: int = 5432
    DB_NAME: str
    DB_USER: str
    DB_PASSWORD: SecretStr
    DB_SCHEMA: str = "public"
    DB_SSLMODE: str = "prefer"

    # Authentication & Security

    JWT_SECRET_KEY: str
    JWT_ALGORITHM: str = "HS256"

    ACCESS_TOKEN_EXPIRE_MINUTES: int = 30
    REFRESH_TOKEN_EXPIRE_DAYS: int = 7

    # OTP Security

    OTP_SECRET_KEY: SecretStr

    @field_validator("OTP_SECRET_KEY")
    @classmethod
    def validate_otp_secret(cls, value: SecretStr) -> SecretStr:

        if len(value.get_secret_value().encode("utf-8")) < 32:
            raise ValueError(
                "OTP secret key must contain at least 32 bytes."
            )

        return value


    # Email Configuration

    EMAIL_DELIVERY_MODE: str = "disabled"
    SMTP_HOST: str = ""
    SMTP_PORT: int = 587
    SMTP_USERNAME: str = ""
    SMTP_PASSWORD: SecretStr = SecretStr("")
    SMTP_FROM_EMAIL: str = ""
    SMTP_FROM_NAME: str = "Bosla"
    SMTP_USE_TLS: bool = True
    SMTP_TIMEOUT_SECONDS: int = 15


    # Push Notifications

    PUSH_ENABLED: bool = False
    FCM_PROJECT_ID: str = ""

    # Database Connection URL

    @property
    def DATABASE_URL(self) -> URL:

        return URL.create(
            drivername="postgresql+psycopg",
            username=self.DB_USER,
            password=self.DB_PASSWORD.get_secret_value(),
            host=self.DB_HOST,
            port=self.DB_PORT,
            database=self.DB_NAME,
            query={"sslmode": self.DB_SSLMODE},
        )

    # Environment Configuration

    model_config = SettingsConfigDict(
        env_file=BASE_DIR / ".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )


settings = Settings()
