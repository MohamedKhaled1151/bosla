"""Advanced session tracking and presence automation."""

from datetime import timedelta

from fastapi import HTTPException
from sqlalchemy import text

from app.services.focus_service import FocusService


class AdvancedTrackingService(FocusService):

    PRESENCE_INTERVAL_SECONDS = 900
    PRESENCE_TIMEOUT_SECONDS = 60

    # Manual Time Tracking

    def create_manual_session(self, user_id, request):

        with self.transaction():

            now = self.now()

            if request.ended_at > now:

                raise HTTPException(
                    status_code=400,
                    detail="Manual sessions cannot end in the future.",
                )

            activity = self.one(
                """
                SELECT id
                FROM public.activities
                WHERE id = :activity_id
                  AND user_id = :user_id
                  AND is_archived = false
                FOR SHARE
                """,
                activity_id=request.activity_id,
                user_id=user_id,
            )

            if activity is None:

                raise HTTPException(
                    status_code=404,
                    detail="Activity not found.",
                )

            return self.one(
                """
                INSERT INTO public.time_sessions (
                    user_id,
                    activity_id,
                    task_id,
                    session_type,
                    status,
                    started_at,
                    ended_at,
                    source_platform,
                    notes
                )
                VALUES (
                    :user_id,
                    :activity_id,
                    :task_id,
                    'manual',
                    'completed',
                    :started_at,
                    :ended_at,
                    :source_platform,
                    :notes
                )
                RETURNING *
                """,
                user_id=user_id,
                **request.model_dump(),
            )

    # Session Duration

    def _duration(self, session, now):

        effective_end = session["ended_at"] or now

        total = max(
            0,
            (effective_end - session["started_at"])
                .total_seconds(),
        )

        pauses = self.many(
            """
            SELECT paused_at, resumed_at
            FROM public.session_pauses
            WHERE session_id = :session_id
            ORDER BY paused_at
            """,
            session_id=session["id"],
        )

        paused = 0.0

        for pause in pauses:

            pause_start = max(
                pause["paused_at"],
                session["started_at"],
            )

            pause_end = min(
                pause["resumed_at"] or effective_end,
                effective_end,
            )

            paused += max(
                0,
                (pause_end - pause_start).total_seconds(),
            )

        paused = min(paused, total)

        return {
            "total_seconds": int(total),
            "paused_seconds": int(paused),
            "active_seconds": int(total - paused),
        }

    def session_duration(self, user_id, session_id):

        with self.transaction():

            session = self.lock_session(
                user_id,
                session_id,
            )

            return {
                "session_id": session_id,
                "status": session["status"],
                "server_time": self.now(),
                **self._duration(session, self.now()),
            }

    # Session Recovery

    def recover_session(self, user_id):

        with self.transaction():

            session = self.one(
                """
                SELECT *
                FROM public.time_sessions
                WHERE user_id = :user_id
                  AND status IN ('running', 'paused')
                FOR UPDATE
                """,
                user_id=user_id,
            )

            if session is None:

                return {
                    "has_active_session": False,
                    "session": None,
                    "duration": None,
                    "pending_presence": None,
                }

            now = self.now()

            pending = self.one(
                """
                SELECT *
                FROM public.presence_checks
                WHERE session_id = :session_id
                  AND status = 'pending'
                  AND expires_at > :now
                """,
                session_id=session["id"],
                now=now,
            )

            return {
                "has_active_session": True,
                "session": session,
                "duration": self._duration(session, now),
                "pending_presence": pending,
                "server_time": now,
            }

    # Automatic Presence Expiration

    def _expire_presence(self, session_id, now):

        result = self.db.execute(
            text("""
                UPDATE public.presence_checks
                SET status = 'expired'
                WHERE session_id = :session_id
                  AND status = 'pending'
                  AND expires_at <= :now
            """),
            {
                "session_id": session_id,
                "now": now,
            },
        )

        return result.rowcount

    # Smart Presence Automation

    def presence_tick(self, user_id, session_id):

        with self.transaction():

            session = self.lock_session(
                user_id,
                session_id,
            )

            now = self.now()

            expired_count = self._expire_presence(
                session_id,
                now,
            )

            result = {
                "session_id": session_id,
                "expired_count": expired_count,
                "presence_created": False,
                "presence": None,
            }

            if (
                session["status"] != "running"
                or session["session_type"] != "focus"
            ):

                return result

            pending = self.one(
                """
                SELECT *
                FROM public.presence_checks
                WHERE session_id = :session_id
                  AND status = 'pending'
                """,
                session_id=session_id,
            )

            if pending:

                result["presence"] = pending

                return result

            last_check = self.one(
                """
                SELECT requested_at
                FROM public.presence_checks
                WHERE session_id = :session_id
                ORDER BY requested_at DESC
                LIMIT 1
                """,
                session_id=session_id,
            )

            reference = (
                last_check["requested_at"]
                if last_check
                else session["started_at"]
            )

            last_pause = self.one(
                """
                SELECT MAX(resumed_at) AS resumed_at
                FROM public.session_pauses
                WHERE session_id = :session_id
                """,
                session_id=session_id,
            )

            if last_pause and last_pause["resumed_at"]:

                reference = max(
                    reference,
                    last_pause["resumed_at"],
                )

            elapsed = (now - reference).total_seconds()

            if elapsed < self.PRESENCE_INTERVAL_SECONDS:

                return result

            presence = self.one(
                """
                INSERT INTO public.presence_checks (
                    session_id,
                    status,
                    requested_at,
                    expires_at
                )
                VALUES (
                    :session_id,
                    'pending',
                    :now,
                    :expires_at
                )
                RETURNING *
                """,
                session_id=session_id,
                now=now,
                expires_at=now + timedelta(
                    seconds=self.PRESENCE_TIMEOUT_SECONDS
                ),
            )


            self.db.execute(
                text("""
                    INSERT INTO public.notifications (
                        user_id,
                        notification_type,
                        title,
                        message,
                        priority,
                        data,
                        scheduled_at
                    )
                    VALUES (
                        :user_id,
                        'presence_check',
                        'Are you still focusing?',
                        'Confirm your presence to continue tracking.',
                        'high',
                        jsonb_build_object(
                            'session_id', CAST(:session_id AS TEXT),
                            'presence_id', CAST(:presence_id AS TEXT)
                        ),
                        :now
                    )
                """),
                {
                    "user_id": user_id,
                    "session_id": session_id,
                    "presence_id": presence["id"],
                    "now": now,
                },
            )

            result["presence_created"] = True
            result["presence"] = presence

            return result
