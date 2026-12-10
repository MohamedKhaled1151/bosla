"""Process queued push notification deliveries."""

from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.config import settings

from app.services.push_notification_service import (
    PushNotificationService,
    PushDeliveryError,
    InvalidPushTokenError,
)

class PushWorker:

    MAX_ATTEMPTS = 3

    def __init__(self, engine, sender=None):

        self.engine = engine

        self.sender = (
            sender or PushNotificationService()
        )

    def queue_notifications(self):

        with Session(self.engine) as db:

            result = db.execute(
                text("""
                    INSERT INTO public.notification_deliveries (
                        user_id,
                        notification_id,
                        device_id,
                        channel,
                        status,
                        attempts
                    )

                    SELECT
                        n.user_id,
                        n.id,
                        d.id,
                        'push',
                        'pending',
                        0

                    FROM public.notifications AS n

                    JOIN public.devices AS d
                        ON d.user_id = n.user_id

                    JOIN public.users AS u
                        ON u.id = n.user_id

                    WHERE n.scheduled_at <= clock_timestamp()
                      AND n.read_at IS NULL
                      AND d.is_active = true
                      AND d.push_token IS NOT NULL
                      AND d.push_token <> ''
                      AND u.status = 'active'
                      AND u.email_verified_at IS NOT NULL
                      AND u.deleted_at IS NULL

                      AND (
                          n.notification_type <> 'presence_check'
                          OR EXISTS (
                              SELECT 1
                              FROM public.presence_checks AS p
                              WHERE p.id::text =
                                  n.data->>'presence_id'
                                AND p.status = 'pending'
                                AND p.expires_at > clock_timestamp()
                          )
                      )

                      AND NOT EXISTS (
                          SELECT 1
                          FROM public.notification_deliveries AS nd
                          WHERE nd.notification_id = n.id
                            AND nd.device_id = d.id
                            AND nd.channel = 'push'
                      )

                    ORDER BY n.scheduled_at, n.id, d.id

                    LIMIT 500

                    ON CONFLICT (
                        notification_id,
                        device_id,
                        channel
                    )
                    DO NOTHING
                """)
            )

            count = result.rowcount

            db.commit()

            return count

    def process_one(self):

        with Session(self.engine) as db:

            delivery = db.execute(
                text("""
                    SELECT
                        nd.id,
                        nd.device_id,
                        nd.attempts,
                        d.push_token,
                        d.is_active,
                        n.id AS notification_id,
                        n.title,
                        n.message,
                        n.data,
                        n.notification_type,
                        n.read_at,
                        u.status AS user_status,
                        u.email_verified_at,
                        u.deleted_at,

                        (
                            SELECT p.expires_at
                            FROM public.presence_checks AS p
                            WHERE p.id::text =
                                n.data->>'presence_id'
                              AND p.status = 'pending'
                        ) AS presence_expires_at

                    FROM public.notification_deliveries AS nd

                    JOIN public.notifications AS n
                        ON n.id = nd.notification_id

                    JOIN public.devices AS d
                        ON d.id = nd.device_id

                    JOIN public.users AS u
                        ON u.id = nd.user_id

                    WHERE nd.channel = 'push'
                      AND nd.status = 'pending'
                      AND nd.attempts < :max_attempts

                      AND (
                          nd.attempts = 0
                          OR nd.updated_at <= (
                              clock_timestamp()
                              - INTERVAL '60 seconds'
                          )
                      )

                    ORDER BY n.scheduled_at, nd.id

                    LIMIT 1

                    FOR UPDATE OF nd SKIP LOCKED
                """),
                {"max_attempts": self.MAX_ATTEMPTS},
            ).mappings().one_or_none()

            if delivery is None:
                return None

            now = db.execute(
                text("SELECT clock_timestamp()")
            ).scalar_one()

            eligible = (
                delivery["is_active"]
                and delivery["push_token"]
                and delivery["read_at"] is None
                and delivery["user_status"] == "active"
                and delivery["email_verified_at"] is not None
                and delivery["deleted_at"] is None
            )

            ttl_seconds = 300

            if delivery["notification_type"] == "presence_check":

                expires_at = delivery["presence_expires_at"]

                eligible = (
                    eligible
                    and expires_at is not None
                    and expires_at > now
                )

                if eligible:
                    ttl_seconds = int(
                        (expires_at - now).total_seconds()
                    )
                    eligible = ttl_seconds > 0

            if not eligible:

                db.execute(
                    text("""
                        UPDATE public.notification_deliveries
                        SET status = 'failed',
                            error_message = 'Delivery no longer eligible'
                        WHERE id = :id
                    """),
                    {"id": delivery["id"]},
                )

                db.commit()

                return "skipped"

            attempts = delivery["attempts"] + 1

            try:

                data = {
                    **(delivery["data"] or {}),
                    "notification_id": str(
                        delivery["notification_id"]
                    ),
                    "notification_type":
                        delivery["notification_type"],
                }

                message_id = self.sender.send(
                    token=delivery["push_token"],
                    title=delivery["title"],
                    body=delivery["message"],
                    data=data,
                    ttl_seconds=ttl_seconds,
                )

                db.execute(
                    text("""
                        UPDATE public.notification_deliveries
                        SET status = 'sent',
                            attempts = :attempts,
                            provider_message_id = :message_id,
                            sent_at = clock_timestamp(),
                            error_message = NULL
                        WHERE id = :id
                    """),
                    {
                        "id": delivery["id"],
                        "attempts": attempts,
                        "message_id": message_id,
                    },
                )

                outcome = "sent"

            except InvalidPushTokenError:

                db.execute(
                    text("""
                        UPDATE public.notification_deliveries
                        SET status = 'failed',
                            attempts = :attempts,
                            error_message = 'Invalid push token'
                        WHERE id = :id
                    """),
                    {
                        "id": delivery["id"],
                        "attempts": attempts,
                    },
                )

                outcome = "failed"

            except PushDeliveryError:

                status = (
                    "failed"
                    if attempts >= self.MAX_ATTEMPTS
                    else "pending"
                )

                db.execute(
                    text("""
                        UPDATE public.notification_deliveries
                        SET status = :status,
                            attempts = :attempts,
                            error_message = 'Push delivery failed'
                        WHERE id = :id
                    """),
                    {
                        "id": delivery["id"],
                        "status": status,
                        "attempts": attempts,
                    },
                )

                outcome = status

            db.commit()

            return outcome

    def run_once(self, limit=20):

        if not settings.PUSH_ENABLED:

            return {"disabled": True}

        result = {
            "queued": self.queue_notifications(),
            "sent": 0,
            "pending": 0,
            "failed": 0,
            "skipped": 0,
        }

        for _ in range(limit):

            outcome = self.process_one()

            if outcome is None:
                break

            result[outcome] += 1

        return result
