"""Authentication rate limiting."""

from ipaddress import ip_address
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.repositories.auth_security_event_repository import (
    AuthSecurityEventRepository,
)


class AuthRateLimitService:

    WINDOW_SECONDS = 600

    IP_LIMITS = {
        "otp_request": 20,
        "otp_verification": 50,
        "password_reset_request": 20,
        "password_reset": 50,
        "password_change": 30,
    }

    def __init__(self, db: Session):

        self.db = db
        self.events = AuthSecurityEventRepository(db)

    def allow_ip(
        self,
        event_type: str,
        client_ip: str | None,
    ) -> bool:

        if event_type not in self.IP_LIMITS:
            raise ValueError("Unsupported rate limit event.")

        if client_ip is None:
            return False

        try:
            address = ip_address(client_ip)

            if address.version == 6:
                address = address.ipv4_mapped or address

            normalized_ip = str(address)

        except ValueError:
            return False

        lock_key = (
            f"auth-rate-limit:{event_type}:{normalized_ip}"
        )

        self.db.execute(
            text("""
                SELECT pg_advisory_xact_lock(
                    hashtextextended(:lock_key, 0)
                )
            """),
            {"lock_key": lock_key},
        )

        recent_events = self.events.count_recent_ip_events(
            event_type=event_type,
            ip_address=normalized_ip,
            window_seconds=self.WINDOW_SECONDS,
        )

        return recent_events < self.IP_LIMITS[event_type]
