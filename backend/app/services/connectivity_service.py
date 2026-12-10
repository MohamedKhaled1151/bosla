from contextlib import contextmanager

from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session


class ConnectivityService:

    def __init__(self, db: Session):
        self.db = db

    @contextmanager
    def transaction(self):

        try:

            yield
            self.db.commit()

        except IntegrityError as error:

            self.db.rollback()

            raise HTTPException(
                status_code=409,
                detail="Invalid or conflicting data",
            ) from error

        except Exception:

            self.db.rollback()
            raise

    def one(self, query, **params):

        row = self.db.execute(
            text(query), params
        ).mappings().first()

        return dict(row) if row else None

    def many(self, query, **params):

        rows = self.db.execute(
            text(query), params
        ).mappings().all()

        return [dict(row) for row in rows]

    def notifications(
        self, user_id, limit=50, offset=0
    ):

        return self.many(
            """
            SELECT *

            FROM public.notifications

            WHERE user_id = :user_id
              AND scheduled_at <= CURRENT_TIMESTAMP

            ORDER BY scheduled_at DESC, id

            LIMIT :limit OFFSET :offset
            """,
            user_id=user_id,
            limit=limit,
            offset=offset,
        )

    def unread_count(self, user_id):

        return self.one(
            """
            SELECT COUNT(*) AS unread_count

            FROM public.notifications

            WHERE user_id = :user_id
              AND read_at IS NULL
              AND scheduled_at <= CURRENT_TIMESTAMP
            """,
            user_id=user_id,
        )

    def mark_read(
        self, user_id, notification_id
    ):

        with self.transaction():

            result = self.one(
                """
                UPDATE public.notifications

                SET read_at = COALESCE(
                    read_at,
                    clock_timestamp()
                )

                WHERE id = :id
                  AND user_id = :user_id
                  AND scheduled_at <= CURRENT_TIMESTAMP

                RETURNING *
                """,
                id=notification_id,
                user_id=user_id,
            )

            if result is None:

                raise HTTPException(
                    status_code=404,
                    detail="Notification not found",
                )

            return result

    def mark_all_read(self, user_id):

        with self.transaction():

            result = self.db.execute(
                text("""
                    UPDATE public.notifications

                    SET read_at = clock_timestamp()

                    WHERE user_id = :user_id
                      AND read_at IS NULL
                      AND scheduled_at <= CURRENT_TIMESTAMP
                """),
                {"user_id": user_id},
            )

            return {
                "updated_count": result.rowcount
            }

    def devices(self, user_id):

        return self.many(
            """
            SELECT
                id,
                user_id,
                device_identifier,
                device_name,
                platform,
                os_version,
                app_version,
                is_active,
                last_seen_at,
                last_synced_at,
                created_at,
                updated_at

            FROM public.devices

            WHERE user_id = :user_id

            ORDER BY created_at DESC, id
            """,
            user_id=user_id,
        )

    def register_device(self, user_id, request):

        with self.transaction():

            return self.one(
                """
                INSERT INTO public.devices (
                    user_id,
                    device_identifier,
                    device_name,
                    platform,
                    os_version,
                    app_version,
                    push_token,
                    is_active,
                    last_seen_at
                )

                VALUES (
                    :user_id,
                    :device_identifier,
                    :device_name,
                    :platform,
                    :os_version,
                    :app_version,
                    :push_token,
                    true,
                    clock_timestamp()
                )

                ON CONFLICT (
                    user_id,
                    device_identifier
                )

                DO UPDATE SET

                    device_name = EXCLUDED.device_name,
                    platform = EXCLUDED.platform,
                    os_version = EXCLUDED.os_version,
                    app_version = EXCLUDED.app_version,
                    push_token = EXCLUDED.push_token,
                    is_active = true,
                    last_seen_at = clock_timestamp()

                RETURNING
                    id,
                    user_id,
                    device_identifier,
                    device_name,
                    platform,
                    os_version,
                    app_version,
                    is_active,
                    last_seen_at,
                    last_synced_at
                """,
                user_id=user_id,
                **request.model_dump(),
            )

    def update_device(
        self, user_id, device_id, request
    ):

        data = request.model_dump(
            exclude_unset=True
        )

        allowed_fields = {
            "device_name",
            "os_version",
            "app_version",
            "push_token",
        }

        if not set(data).issubset(
            allowed_fields
        ):
            raise HTTPException(
                status_code=422,
                detail="Invalid device fields",
            )

        assignments = [
            f"{field} = :{field}"
            for field in data
        ]

        assignments.append(
            "last_seen_at = clock_timestamp()"
        )

        with self.transaction():

            result = self.one(
                f"""
                UPDATE public.devices

                SET {", ".join(assignments)}

                WHERE id = :id
                  AND user_id = :user_id
                  AND is_active = true

                RETURNING
                    id,
                    user_id,
                    device_identifier,
                    device_name,
                    platform,
                    os_version,
                    app_version,
                    is_active,
                    last_seen_at,
                    last_synced_at
                """,
                id=device_id,
                user_id=user_id,
                **data,
            )

            if result is None:

                raise HTTPException(
                    status_code=404,
                    detail="Active device not found",
                )

            return result

    def deactivate_device(
        self, user_id, device_id
    ):

        with self.transaction():

            result = self.one(
                """
                UPDATE public.devices

                SET
                    is_active = false,
                    push_token = NULL

                WHERE id = :id
                  AND user_id = :user_id

                RETURNING id, is_active
                """,
                id=device_id,
                user_id=user_id,
            )

            if result is None:

                raise HTTPException(
                    status_code=404,
                    detail="Device not found",
                )

            return result

    def heartbeat(
        self, user_id, device_id
    ):

        with self.transaction():

            result = self.one(
                """
                UPDATE public.devices

                SET last_seen_at = clock_timestamp()

                WHERE id = :id
                  AND user_id = :user_id
                  AND is_active = true

                RETURNING
                    id,
                    last_seen_at
                """,
                id=device_id,
                user_id=user_id,
            )

            if result is None:

                raise HTTPException(
                    status_code=404,
                    detail="Active device not found",
                )

            return result

    def queue_sync(self, user_id, request):

        with self.transaction():

            device = self.one(
                """
                SELECT id

                FROM public.devices

                WHERE id = :id
                  AND user_id = :user_id
                  AND is_active = true

                FOR UPDATE
                """,
                id=request.device_id,
                user_id=user_id,
            )

            if device is None:

                raise HTTPException(
                    status_code=404,
                    detail="Active device not found",
                )

            data = request.model_dump()

            result = self.one(
                """
                INSERT INTO public.sync_operations (
                    user_id,
                    device_id,
                    operation_id,
                    entity_type,
                    entity_id,
                    operation_type,
                    client_created_at,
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
                    'pending'
                )

                ON CONFLICT (
                    user_id,
                    operation_id
                )

                DO NOTHING

                RETURNING *
                """,
                user_id=user_id,
                **data,
            )

            if result is None:

                result = self.one(
                    """
                    SELECT *

                    FROM public.sync_operations

                    WHERE user_id = :user_id
                      AND operation_id = :operation_id
                    """,
                    user_id=user_id,
                    operation_id=request.operation_id,
                )

                for field, value in data.items():

                    if result[field] != value:

                        raise HTTPException(
                            status_code=409,
                            detail="Operation ID already used",
                        )

            return result

    def sync_history(
        self, user_id, limit=50, offset=0
    ):

        return self.many(
            """
            SELECT *

            FROM public.sync_operations

            WHERE user_id = :user_id

            ORDER BY created_at DESC, id

            LIMIT :limit OFFSET :offset
            """,
            user_id=user_id,
            limit=limit,
            offset=offset,
        )