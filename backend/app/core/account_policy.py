"""Central authentication account access policy."""

from datetime import datetime


def can_access_account(
    status: str,
    email_verified_at: datetime | None,
    deleted_at: datetime | None = None,
) -> bool:

    return (
        status == "active"
        and email_verified_at is not None
        and deleted_at is None
    )


def can_verify_email(
    status: str,
    email_verified_at: datetime | None,
    deleted_at: datetime | None = None,
) -> bool:

    return (
        status in ("pending", "active")
        and email_verified_at is None
        and deleted_at is None
    )


def can_reset_password(
    status: str,
    email_verified_at: datetime | None,
    deleted_at: datetime | None = None,
) -> bool:

    return can_access_account(
        status=status,
        email_verified_at=email_verified_at,
        deleted_at=deleted_at,
    )
