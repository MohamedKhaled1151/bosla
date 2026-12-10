"""Authentication abuse protection and audit logging."""

import hashlib
import hmac

from ipaddress import ip_address

from fastapi import HTTPException
from sqlalchemy import text

from app.core.config import settings


class AuthGuardService:

    WINDOW_SECONDS = 600

    LIMITS = {
        "token_refresh": {
            "ip": 120,
            "identifier": 20,
        },

        "login": {
            "ip": 30,
            "identifier": 10,
        },
        "registration": {
            "ip": 10,
            "identifier": 5,
        },
    }

    def __init__(self, db):

        self.db = db

    def normalize_ip(self, client_ip):

        try:

            address = ip_address(client_ip)

            if address.version == 6:
                address = address.ipv4_mapped or address

            return str(address)

        except (ValueError, TypeError):

            raise HTTPException(
                status_code=400,
                detail="Invalid client address.",
            ) from None

    def identifier_hash(self, email):

        normalized = str(email).strip().lower()

        secret = (
            settings.OTP_SECRET_KEY
            .get_secret_value()
            .encode("utf-8")
        )

        return hmac.new(
            secret,
            f"auth-guard:{normalized}".encode("utf-8"),
            hashlib.sha256,
        ).hexdigest()

    def reserve(self, event_type, email, client_ip):

        if event_type not in self.LIMITS:
            raise ValueError("Unsupported authentication event.")

        normalized_ip = self.normalize_ip(client_ip)
        identifier = self.identifier_hash(email)

        limits = self.LIMITS[event_type]

        try:

            lock_keys = sorted([
                f"auth-guard:{event_type}:ip:{normalized_ip}",
                f"auth-guard:{event_type}:email:{identifier}",
            ])

            for key in lock_keys:

                self.db.execute(
                    text("""
                        SELECT pg_advisory_xact_lock(
                            hashtextextended(:key, 0)
                        )
                    """),
                    {"key": key},
                )

            counts = self.db.execute(
                text("""
                    SELECT

                        COUNT(*) FILTER (
                            WHERE ip_address =
                                CAST(:ip AS INET)
                        ) AS ip_count,

                        COUNT(*) FILTER (
                            WHERE identifier_hash =
                                :identifier
                        ) AS identifier_count

                    FROM public.auth_security_events

                    WHERE event_type = :event_type

                      AND metadata->>'phase' =
                          'admission'

                      AND created_at >= (
                          clock_timestamp()
                          - (:window * INTERVAL '1 second')
                      )
                """),
                {
                    "ip": normalized_ip,
                    "identifier": identifier,
                    "event_type": event_type,
                    "window": self.WINDOW_SECONDS,
                },
            ).mappings().one()

            if (
                counts["ip_count"] >= limits["ip"]
                or counts["identifier_count"] >= limits["identifier"]
            ):

                self.db.rollback()

                raise HTTPException(
                    status_code=429,
                    detail="Too many attempts. Try again later.",
                    headers={
                        "Retry-After": str(
                            self.WINDOW_SECONDS
                        ),
                    },
                )

            self.db.execute(
                text("""
                    INSERT INTO public.auth_security_events (
                        event_type,
                        outcome,
                        identifier_hash,
                        ip_address,
                        metadata,
                        created_at
                    )
                    VALUES (
                        :event_type,
                        'success',
                        :identifier,
                        CAST(:ip AS INET),
                        '{"phase":"admission"}'::jsonb,
                        clock_timestamp()
                    )
                """),
                {
                    "event_type": event_type,
                    "identifier": identifier,
                    "ip": normalized_ip,
                },
            )

            self.db.commit()

            return {
                "identifier": identifier,
                "ip": normalized_ip,
                "event_type": event_type,
            }

        except Exception:

            self.db.rollback()
            raise

    def record(self, admission, outcome):

        if outcome not in ("success", "failure"):
            raise ValueError("Invalid authentication outcome.")

        try:

            self.db.execute(
                text("""
                    INSERT INTO public.auth_security_events (
                        event_type,
                        outcome,
                        identifier_hash,
                        ip_address,
                        metadata,
                        created_at
                    )
                    VALUES (
                        :event_type,
                        :outcome,
                        :identifier,
                        CAST(:ip AS INET),
                        '{"phase":"result"}'::jsonb,
                        clock_timestamp()
                    )
                """),
                {
                    **admission,
                    "outcome": outcome,
                },
            )

            self.db.commit()

        except Exception:

            self.db.rollback()
            raise
