"""Authentication security event persistence."""

from uuid import UUID

from sqlalchemy import text
from sqlalchemy.orm import Session


class AuthSecurityEventRepository:

    def __init__(self, db: Session):

        self.db = db

    def create(
        self,
        event_type: str,
        outcome: str,
        user_id: UUID | None = None,
        identifier_hash: str | None = None,
        ip_address: str | None = None,
        user_agent: str | None = None,
    ) -> UUID:

        result = self.db.execute(
            text("""
                INSERT INTO public.auth_security_events (
                    user_id,
                    event_type,
                    outcome,
                    identifier_hash,
                    ip_address,
                    user_agent
                )
                VALUES (
                    :user_id,
                    :event_type,
                    :outcome,
                    :identifier_hash,
                    CAST(:ip_address AS INET),
                    :user_agent
                )
                RETURNING id
            """),
            {
                "user_id": user_id,
                "event_type": event_type,
                "outcome": outcome,
                "identifier_hash": identifier_hash,
                "ip_address": ip_address,
                "user_agent": (
                    user_agent[:512] if user_agent else None
                ),
            },
        )

        return result.scalar_one()

    def count_recent_events(
        self,
        event_type: str,
        identifier_hash: str,
        window_seconds: int,
        outcome: str | None = None,
    ) -> int:

        if window_seconds <= 0:
            raise ValueError("Invalid security time window.")

        if not identifier_hash:
            raise ValueError("Identifier hash is required.")

        result = self.db.execute(
            text("""
                SELECT COUNT(*)
                FROM public.auth_security_events
                WHERE event_type = :event_type
                  AND identifier_hash = :identifier_hash
                  AND created_at >= (
                      clock_timestamp()
                      - make_interval(secs => :window_seconds)
                  )
                  AND (
                      CAST(:outcome AS TEXT) IS NULL
                      OR outcome = :outcome
                  )
            """),
            {
                "event_type": event_type,
                "identifier_hash": identifier_hash,
                "window_seconds": window_seconds,
                "outcome": outcome,
            },
        )

        return result.scalar_one()

    def count_recent_ip_events(
        self,
        event_type: str,
        ip_address: str,
        window_seconds: int,
    ) -> int:

        if window_seconds <= 0:
            raise ValueError("Invalid security time window.")

        if not ip_address:
            raise ValueError("IP address is required.")

        result = self.db.execute(
            text("""
                SELECT COUNT(*)
                FROM public.auth_security_events
                WHERE event_type = :event_type
                  AND ip_address = CAST(:ip_address AS INET)
                  AND created_at >= (
                      clock_timestamp()
                      - make_interval(secs => :window_seconds)
                  )
            """),
            {
                "event_type": event_type,
                "ip_address": ip_address,
                "window_seconds": window_seconds,
            },
        )

        return result.scalar_one()
