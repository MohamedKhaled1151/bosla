"""Transactional synchronization and device commands."""

import json

from contextlib import contextmanager

from fastapi import HTTPException
from fastapi.encoders import jsonable_encoder
from pydantic import ValidationError

from sqlalchemy import text
from sqlalchemy.exc import DBAPIError

from app.services.connectivity_service import (
    ConnectivityService,
)

from app.services.focus_service import FocusService

from app.schemas.focus import (
    FocusStartRequest,
    FocusPauseRequest,
    FocusEndRequest,
)


class TransactionalFocusService(FocusService):

    @contextmanager
    def transaction(self):

        # The synchronization service owns the transaction.

        yield


class SynchronizationService(ConnectivityService):

    def _device(self, user_id, device_id):

        device = self.one(
            """
            SELECT id, platform
            FROM public.devices
            WHERE id = :id
              AND user_id = :user_id
              AND is_active = true
            FOR SHARE
            """,
            id=device_id,
            user_id=user_id,
        )

        if device is None:

            raise HTTPException(
                status_code=404,
                detail="Active device not found.",
            )

        return device

    def _task_update(self, user_id, request):

        task = self.one(
            """
            SELECT *
            FROM public.tasks
            WHERE id = :id
              AND user_id = :user_id
            FOR UPDATE
            """,
            id=request.task_id,
            user_id=user_id,
        )

        if task is None:

            raise HTTPException(
                status_code=404,
                detail="Task not found.",
            )

        if task["updated_at"] != request.base_updated_at:

            raise HTTPException(
                status_code=409,
                detail="Task was modified on another device.",
            )

        result = self.one(
            """
            UPDATE public.tasks

            SET status = CAST(:status AS VARCHAR),

                completed_at = CASE
                    WHEN CAST(:status AS VARCHAR) = 'completed'
                    THEN COALESCE(
                        completed_at,
                        clock_timestamp()
                    )
                    ELSE NULL
                END

            WHERE id = :id
              AND user_id = :user_id

            RETURNING *
            """,
            id=request.task_id,
            user_id=user_id,
            status=request.status,
        )

        return result

    def _session_command(self, user_id, device, request):

        service = TransactionalFocusService(self.db)

        if request.action == "start":

            payload = FocusStartRequest(
                activity_id=request.activity_id,
                device_id=device["id"],
                session_type=request.session_type,
                source_platform=device["platform"],
                target_duration_seconds=(
                    request.target_duration_seconds
                ),
            )

            return service.start(user_id, payload)

        session = service.lock_session(
            user_id,
            request.session_id,
        )

        if session["updated_at"] != request.base_updated_at:

            raise HTTPException(
                status_code=409,
                detail="Session was modified on another device.",
            )

        if request.action == "pause":

            return service.pause(
                user_id,
                request.session_id,
                FocusPauseRequest(
                    reason="Device synchronization"
                ),
            )

        if request.action == "resume":

            return service.resume(
                user_id,
                request.session_id,
            )

        return service.end(
            user_id,
            request.session_id,
            FocusEndRequest(status="completed"),
        )

    def execute(
        self,
        user_id,
        request,
        entity_type,
    ):

        if entity_type not in ("task", "time_session"):
            raise ValueError("Unsupported entity type.")

        payload = request.model_dump(mode="json")

        try:

            self.db.execute(
                text("""
                    SELECT pg_advisory_xact_lock(
                        hashtextextended(:key, 0)
                    )
                """),
                {"key": f"sync:{user_id}"},
            )

            device = self._device(
                user_id,
                request.device_id,
            )

            previous = self.one(
                """
                SELECT *
                FROM public.sync_operations

                WHERE user_id = :user_id
                  AND operation_id = :operation_id
                """,
                user_id=user_id,
                operation_id=request.operation_id,
            )

            if previous is not None:

                if (
                    previous["payload"] != payload
                    or previous["entity_type"] != entity_type
                ):

                    raise HTTPException(
                        status_code=409,
                        detail="Operation ID already used.",
                    )

                self.db.commit()

                return previous

            entity_id = (
                request.task_id
                if entity_type == "task"
                else request.session_id
            )

            operation_type = (
                "create"
                if entity_type == "time_session"
                and request.action == "start"
                else "update"
            )

            operation = self.one(
                """
                INSERT INTO public.sync_operations (
                    user_id,
                    device_id,
                    operation_id,
                    entity_type,
                    entity_id,
                    operation_type,
                    client_created_at,
                    base_updated_at,
                    payload,
                    status
                )

                VALUES (
                    :user_id,
                    :device_id,
                    :operation_id,
                    :entity_type,
                    :entity_id,
                    :operation_type,
                    :client_created_at,
                    :base_updated_at,
                    CAST(:payload AS JSONB),
                    'processing'
                )

                ON CONFLICT (user_id, operation_id)
                DO NOTHING

                RETURNING *
                """,
                user_id=user_id,
                device_id=request.device_id,
                operation_id=request.operation_id,
                entity_type=entity_type,
                entity_id=entity_id,
                operation_type=operation_type,
                client_created_at=request.client_created_at,
                base_updated_at=request.base_updated_at,
                payload=json.dumps(payload),
            )

            if operation is None:

                raise HTTPException(
                    status_code=409,
                    detail="Operation ID already used.",
                )

            status = "completed"
            error_message = None
            result = None

            try:

                with self.db.begin_nested():

                    if entity_type == "task":

                        result = self._task_update(
                            user_id,
                            request,
                        )

                    else:

                        result = self._session_command(
                            user_id,
                            device,
                            request,
                        )

            except HTTPException as error:

                status = (
                    "conflict"
                    if error.status_code == 409
                    else "failed"
                )

                error_message = str(error.detail)

            except ValidationError:

                status = "failed"
                error_message = "Invalid synchronization payload."

            except DBAPIError as error:

                code = getattr(
                    error.orig,
                    "sqlstate",
                    None,
                )

                if code not in {
                    "23503",
                    "23505",
                    "23514",
                    "23P01",
                    "P0001",
                }:
                    raise

                status = "conflict"

                error_message = "Synchronization data conflict."

            result_json = (
                json.dumps(jsonable_encoder(result))
                if result is not None
                else None
            )

            saved = self.one(
                """
                UPDATE public.sync_operations

                SET status = CAST(:status AS VARCHAR),
                    processed_at = clock_timestamp(),
                    error_message = :error_message,
                    result = CAST(:result AS JSONB),

                    entity_id = COALESCE(
                        :entity_id,
                        entity_id
                    )

                WHERE id = :id
                  AND user_id = :user_id

                RETURNING *
                """,
                id=operation["id"],
                user_id=user_id,
                status=status,
                error_message=error_message,
                result=result_json,
                entity_id=(
                    result["id"]
                    if result is not None
                    else entity_id
                ),
            )

            if status == "completed":

                self.db.execute(
                    text("""
                        UPDATE public.devices

                        SET last_synced_at =
                                clock_timestamp(),

                            last_seen_at =
                                clock_timestamp()

                        WHERE id = :id
                          AND user_id = :user_id
                    """),
                    {
                        "id": request.device_id,
                        "user_id": user_id,
                    },
                )

            self.db.commit()

            return saved

        except Exception:

            self.db.rollback()
            raise
