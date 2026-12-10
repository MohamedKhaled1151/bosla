"""Prepare notification delivery queue."""

from sqlalchemy import text
from sqlalchemy.orm import Session


class NotificationWorker:

    def __init__(self, engine):

        self.engine = engine

    def run_once(self):

        with Session(self.engine) as db:

            try:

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
                            'in_app',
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
                          AND u.status = 'active'
                          AND u.email_verified_at IS NOT NULL
                          AND u.deleted_at IS NULL

                          AND (
                              n.notification_type <> 'presence_check'

                              OR EXISTS (
                                  SELECT 1
                                  FROM public.presence_checks AS p

                                  JOIN public.time_sessions AS s
                                      ON s.id = p.session_id

                                  WHERE p.id::text =
                                      n.data->>'presence_id'

                                    AND s.user_id = n.user_id
                                    AND p.status = 'pending'
                                    AND p.expires_at >
                                        clock_timestamp()
                              )
                          )

                          AND NOT EXISTS (
                              SELECT 1

                              FROM public.notification_deliveries AS nd

                              WHERE nd.notification_id = n.id
                                AND nd.device_id = d.id
                                AND nd.channel = 'in_app'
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

                queued = result.rowcount

                db.commit()

                return {
                    "queued": queued,
                }

            except Exception:

                db.rollback()
                raise
