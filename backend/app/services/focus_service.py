from contextlib import contextmanager
from datetime import timedelta

from fastapi import HTTPException

from sqlalchemy import text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.orm import Session


class FocusService:

    def __init__(self, db: Session):
        self.db = db

    @contextmanager
    def transaction(self):

        try:
            yield
            self.db.commit()

        except DBAPIError as error:

            self.db.rollback()

            code = getattr(
                error.orig, "sqlstate", None
            )

            if code in {
                "23503",
                "23505",
                "23514",
                "23P01",
                "P0001",
                "40P01",
                "40001",
            }:
                raise HTTPException(
                    status_code=409,
                    detail="Session data or state conflict",
                ) from error

            raise

        except Exception:
            self.db.rollback()
            raise

    def one(self, query, **params):

        result = self.db.execute(
            text(query), params
        ).mappings().first()

        return dict(result) if result else None

    def many(self, query, **params):

        result = self.db.execute(
            text(query), params
        ).mappings().all()

        return [dict(row) for row in result]

    def now(self):

        return self.db.execute(
            text("SELECT clock_timestamp()")
        ).scalar_one()

    def lock_session(self, user_id, session_id):

        session = self.one(
            """
            SELECT *
            FROM public.time_sessions
            WHERE id = :session_id
              AND user_id = :user_id
            FOR UPDATE
            """,
            user_id=user_id,
            session_id=session_id,
        )

        if session is None:
            raise HTTPException(
                status_code=404,
                detail="Session not found",
            )

        return session

    def list_sessions(
        self, user_id, limit=50, offset=0
    ):

        return self.many(
            """
            SELECT *
            FROM public.time_sessions
            WHERE user_id = :user_id
            ORDER BY started_at DESC, id
            LIMIT :limit OFFSET :offset
            """,
            user_id=user_id,
            limit=limit,
            offset=offset,
        )

    def active_session(self, user_id):

        return self.one(
            """
            SELECT *
            FROM public.time_sessions
            WHERE user_id = :user_id
              AND status IN ('running', 'paused')
            LIMIT 1
            """,
            user_id=user_id,
        )

    def get_session(self, user_id, session_id):

        session = self.one(
            """
            SELECT *
            FROM public.time_sessions
            WHERE id = :session_id
              AND user_id = :user_id
            """,
            session_id=session_id,
            user_id=user_id,
        )

        if session is None:
            raise HTTPException(
                status_code=404,
                detail="Session not found",
            )

        return session

    def start(self, user_id, request):

        with self.transaction():

            activity = self.one(
                """
                SELECT id
                FROM public.activities
                WHERE id = :activity_id
                  AND user_id = :user_id
                  AND is_archived = false
                FOR SHARE
                """,
                user_id=user_id,
                activity_id=request.activity_id,
            )

            if activity is None:
                raise HTTPException(
                    status_code=404,
                    detail="Activity not found",
                )

            return self.one(
                """
                INSERT INTO public.time_sessions (
                    user_id,
                    activity_id,
                    task_id,
                    plan_item_id,
                    device_id,
                    session_type,
                    target_duration_seconds,
                    source_platform,
                    notes,
                    status,
                    started_at
                )
                VALUES (
                    :user_id,
                    :activity_id,
                    :task_id,
                    :plan_item_id,
                    :device_id,
                    :session_type,
                    :target_duration_seconds,
                    :source_platform,
                    :notes,
                    'running',
                    clock_timestamp()
                )
                RETURNING *
                """,
                user_id=user_id,
                **request.model_dump(),
            )

    def pause(
        self, user_id, session_id, request
    ):

        with self.transaction():

            session = self.lock_session(
                user_id, session_id
            )

            if session["status"] != "running":
                raise HTTPException(
                    status_code=409,
                    detail="Session is not running",
                )

            self.db.execute(
                text("""
                    INSERT INTO public.session_pauses (
                        session_id,
                        paused_at,
                        reason
                    )
                    VALUES (
                        :session_id,
                        clock_timestamp(),
                        :reason
                    )
                """),
                {
                    "session_id": session_id,
                    "reason": request.reason,
                },
            )

            return self.one(
                """
                UPDATE public.time_sessions
                SET status = 'paused'
                WHERE id = :session_id
                  AND user_id = :user_id
                RETURNING *
                """,
                session_id=session_id,
                user_id=user_id,
            )

    def resume(self, user_id, session_id):

        with self.transaction():

            session = self.lock_session(
                user_id, session_id
            )

            if session["status"] != "paused":
                raise HTTPException(
                    status_code=409,
                    detail="Session is not paused",
                )

            pause = self.one(
                """
                UPDATE public.session_pauses
                SET resumed_at = clock_timestamp()
                WHERE session_id = :session_id
                  AND resumed_at IS NULL
                RETURNING id
                """,
                session_id=session_id,
            )

            if pause is None:
                raise HTTPException(
                    status_code=409,
                    detail="Open pause not found",
                )

            return self.one(
                """
                UPDATE public.time_sessions
                SET status = 'running'
                WHERE id = :session_id
                  AND user_id = :user_id
                RETURNING *
                """,
                session_id=session_id,
                user_id=user_id,
            )

    def end(self, user_id, session_id, request):

        with self.transaction():

            session = self.lock_session(
                user_id, session_id
            )

            if session["status"] not in {
                "running", "paused"
            }:
                raise HTTPException(
                    status_code=409,
                    detail="Session already ended",
                )

            ended_at = self.now()

            self.db.execute(
                text("""
                    UPDATE public.session_pauses
                    SET resumed_at = :ended_at
                    WHERE session_id = :session_id
                      AND resumed_at IS NULL
                """),
                {
                    "session_id": session_id,
                    "ended_at": ended_at,
                },
            )

            return self.one(
                """
                UPDATE public.time_sessions
                SET
                    status = :status,
                    ended_at = :ended_at
                WHERE id = :session_id
                  AND user_id = :user_id
                RETURNING *
                """,
                session_id=session_id,
                user_id=user_id,
                status=request.status,
                ended_at=ended_at,
            )

    def create_presence(
        self, user_id, session_id, request
    ):

        with self.transaction():

            session = self.lock_session(
                user_id, session_id
            )

            if session["status"] != "running":
                raise HTTPException(
                    status_code=409,
                    detail="Session is not running",
                )

            now = self.now()

            self.db.execute(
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

            pending = self.one(
                """
                SELECT id
                FROM public.presence_checks
                WHERE session_id = :session_id
                  AND status = 'pending'
                """,
                session_id=session_id,
            )

            if pending:
                raise HTTPException(
                    status_code=409,
                    detail="Presence check already pending",
                )

            return self.one(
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
                    :requested_at,
                    :expires_at
                )
                RETURNING *
                """,
                session_id=session_id,
                requested_at=now,
                expires_at=now + timedelta(
                    seconds=request.timeout_seconds
                ),
            )

    def respond_presence(
        self,
        user_id,
        session_id,
        presence_id,
        request,
    ):

        with self.transaction():

            self.lock_session(
                user_id, session_id
            )

            presence = self.one(
                """
                SELECT *
                FROM public.presence_checks
                WHERE id = :presence_id
                  AND session_id = :session_id
                FOR UPDATE
                """,
                presence_id=presence_id,
                session_id=session_id,
            )

            if presence is None:
                raise HTTPException(
                    status_code=404,
                    detail="Presence check not found",
                )

            if presence["status"] != "pending":
                raise HTTPException(
                    status_code=409,
                    detail="Presence check already closed",
                )

            now = self.now()

            if now >= presence["expires_at"]:

                return self.one(
                    """
                    UPDATE public.presence_checks
                    SET status = 'expired'
                    WHERE id = :presence_id
                      AND session_id = :session_id
                    RETURNING *
                    """,
                    presence_id=presence_id,
                    session_id=session_id,
                )

            return self.one(
                """
                UPDATE public.presence_checks
                SET
                    status = :status,
                    responded_at = :responded_at,
                    response_platform = :platform
                WHERE id = :presence_id
                  AND session_id = :session_id
                RETURNING *
                """,
                presence_id=presence_id,
                session_id=session_id,
                status=request.status,
                responded_at=now,
                platform=request.response_platform,
            )

    def list_presence(
        self, user_id, session_id
    ):

        self.get_session(user_id, session_id)

        return self.many(
            """
            SELECT *
            FROM public.presence_checks
            WHERE session_id = :session_id
            ORDER BY requested_at DESC, id
            """,
            session_id=session_id,
        )

    def list_pauses(
        self, user_id, session_id
    ):

        self.get_session(user_id, session_id)

        return self.many(
            """
            SELECT *
            FROM public.session_pauses
            WHERE session_id = :session_id
            ORDER BY paused_at, id
            """,
            session_id=session_id,
        )