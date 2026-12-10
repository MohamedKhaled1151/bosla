from uuid import uuid4

from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.core.config import settings
from app.workers.presence_worker import PresenceWorker
from app.workers.notification_worker import NotificationWorker


engine = create_engine(
    settings.DATABASE_URL.set(
        database="bosla_migration_final_test"
    ),
    hide_parameters=True,
)


def run_tests():

    with Session(engine) as db:

        assert db.execute(
            text("SELECT current_database()")
        ).scalar_one() == "bosla_migration_final_test"

        assert db.execute(
            text("SELECT current_user")
        ).scalar_one() == "bosla_backend"

        print("[PASS] Test database and role verified.")

        user_id = db.execute(
            text("""
                INSERT INTO public.users (
                    email,
                    status,
                    email_verified_at
                )
                VALUES (
                    :email,
                    'active',
                    clock_timestamp()
                )
                RETURNING id
            """),
            {"email": f"worker-{uuid4()}@example.com"},
        ).scalar_one()

        activity_id = db.execute(
            text("""
                INSERT INTO public.activities (
                    user_id,
                    name
                )
                VALUES (
                    :user_id,
                    'Worker Test'
                )
                RETURNING id
            """),
            {"user_id": user_id},
        ).scalar_one()

        device_id = db.execute(
            text("""
                INSERT INTO public.devices (
                    user_id,
                    device_identifier,
                    device_name,
                    platform
                )
                VALUES (
                    :user_id,
                    :identifier,
                    'Test Device',
                    'android'
                )
                RETURNING id
            """),
            {
                "user_id": user_id,
                "identifier": str(uuid4()),
            },
        ).scalar_one()

        session_id = db.execute(
            text("""
                INSERT INTO public.time_sessions (
                    user_id,
                    activity_id,
                    session_type,
                    status,
                    started_at
                )
                VALUES (
                    :user_id,
                    :activity_id,
                    'focus',
                    'running',
                    clock_timestamp()
                        - INTERVAL '20 minutes'
                )
                RETURNING id
            """),
            {
                "user_id": user_id,
                "activity_id": activity_id,
            },
        ).scalar_one()

        db.commit()

    print("[PASS] Worker test environment prepared.")

    presence_worker = PresenceWorker(engine)

    presence_worker.run_once()

    with Session(engine) as db:

        presence_id = db.execute(
            text("""
                SELECT id
                FROM public.presence_checks
                WHERE session_id = :id
                  AND status = 'pending'
            """),
            {"id": session_id},
        ).scalar_one()

        print("[PASS] Background presence created.")

        notification_id = db.execute(
            text("""
                SELECT id
                FROM public.notifications
                WHERE user_id = :id
                  AND notification_type = 'presence_check'
                  AND data->>'presence_id' = :presence
            """),
            {
                "id": user_id,
                "presence": str(presence_id),
            },
        ).scalar_one()

        print("[PASS] Presence notification created.")

    presence_worker.run_once()

    with Session(engine) as db:

        count = db.execute(
            text("""
                SELECT COUNT(*)
                FROM public.presence_checks
                WHERE session_id = :id
                  AND status = 'pending'
            """),
            {"id": session_id},
        ).scalar_one()

        assert count == 1

        count = db.execute(
            text("""
                SELECT COUNT(*)
                FROM public.notifications
                WHERE user_id = :id
                  AND data->>'presence_id' = :presence
            """),
            {
                "id": user_id,
                "presence": str(presence_id),
            },
        ).scalar_one()

        assert count == 1

        print("[PASS] Duplicate presence notifications prevented.")

    notifications = NotificationWorker(engine)

    notifications.run_once()

    with Session(engine) as db:

        delivery = db.execute(
            text("""
                SELECT status, channel, attempts

                FROM public.notification_deliveries

                WHERE notification_id = :notification_id
                  AND device_id = :device_id
                  AND channel = 'in_app'
            """),
            {
                "notification_id": notification_id,
                "device_id": device_id,
            },
        ).mappings().one()

        assert delivery["status"] == "pending"
        assert delivery["attempts"] == 0

        print("[PASS] Notification delivery queued.")

    notifications.run_once()

    with Session(engine) as db:

        count = db.execute(
            text("""
                SELECT COUNT(*)
                FROM public.notification_deliveries
                WHERE notification_id = :notification_id
                  AND device_id = :device_id
                  AND channel = 'in_app'
            """),
            {
                "notification_id": notification_id,
                "device_id": device_id,
            },
        ).scalar_one()

        assert count == 1

        print("[PASS] Duplicate delivery prevented.")

    print("[PASS] All 7 background worker checks completed.")


if __name__ == "__main__":

    try:
        run_tests()
    finally:
        engine.dispose()
