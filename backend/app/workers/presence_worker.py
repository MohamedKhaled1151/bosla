"""Background presence scheduling."""

import logging

from sqlalchemy import text
from sqlalchemy.orm import Session

from app.services.advanced_tracking_service import (
    AdvancedTrackingService,
)


logger = logging.getLogger("bosla.presence_worker")


class PresenceWorker:

    def __init__(self, engine):

        self.engine = engine

    def run_once(self):

        with Session(self.engine) as db:

            sessions = db.execute(
                text("""
                    SELECT s.id, s.user_id

                    FROM public.time_sessions AS s

                    JOIN public.users AS u
                        ON u.id = s.user_id

                    WHERE s.status IN ('running', 'paused')
                      AND s.session_type = 'focus'
                      AND u.status = 'active'
                      AND u.email_verified_at IS NOT NULL
                      AND u.deleted_at IS NULL

                    ORDER BY s.started_at, s.id
                """)
            ).mappings().all()

        processed = 0
        created = 0
        expired = 0
        failed = 0

        for session in sessions:

            try:

                with Session(self.engine) as db:

                    service = AdvancedTrackingService(db)

                    result = service.presence_tick(
                        session["user_id"],
                        session["id"],
                    )

                    processed += 1

                    created += int(
                        result["presence_created"]
                    )

                    expired += result["expired_count"]

            except Exception as error:

                failed += 1

                logger.error(
                    "Presence processing failed. type=%s",
                    type(error).__name__,
                )

        return {
            "processed": processed,
            "created": created,
            "expired": expired,
            "failed": failed,
        }
