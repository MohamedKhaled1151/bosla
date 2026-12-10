from uuid import uuid4
from datetime import timedelta

from fastapi import HTTPException
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.core.config import settings

from app.schemas.advanced_tracking import (
    ManualSessionRequest,
)

from app.services.advanced_tracking_service import (
    AdvancedTrackingService,
)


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

        service = AdvancedTrackingService(db)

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
            {"email": f"tracking-{uuid4()}@example.com"},
        ).scalar_one()

        activity_id = db.execute(
            text("""
                INSERT INTO public.activities (
                    user_id,
                    name
                )
                VALUES (
                    :user_id,
                    'Tracking Test'
                )
                RETURNING id
            """),
            {"user_id": user_id},
        ).scalar_one()

        db.commit()

        now = service.now()

        assert not service.recover_session(
            user_id
        )["has_active_session"]

        print("[PASS] Empty recovery state verified.")

        request = ManualSessionRequest(
            activity_id=activity_id,
            started_at=now - timedelta(hours=3),
            ended_at=now - timedelta(hours=2),
        )

        manual = service.create_manual_session(
            user_id,
            request,
        )

        assert manual["status"] == "completed"
        assert manual["session_type"] == "manual"

        print("[PASS] Manual time tracking verified.")

        duration = service.session_duration(
            user_id,
            manual["id"],
        )

        assert duration["active_seconds"] == 3600

        print("[PASS] Manual session duration verified.")

        try:

            service.create_manual_session(
                user_id,
                request,
            )

        except HTTPException as error:

            assert error.status_code == 409

        else:

            raise AssertionError(
                "Overlapping session accepted."
            )

        print("[PASS] Overlapping sessions rejected.")

        future = ManualSessionRequest(
            activity_id=activity_id,
            started_at=now,
            ended_at=now + timedelta(hours=1),
        )

        try:

            service.create_manual_session(
                user_id,
                future,
            )

        except HTTPException as error:

            assert error.status_code == 400

        else:

            raise AssertionError(
                "Future session accepted."
            )

        print("[PASS] Future manual session rejected.")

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

        recovery = service.recover_session(user_id)

        assert recovery["has_active_session"]
        assert recovery["session"]["id"] == session_id
        assert recovery["duration"]["active_seconds"] >= 1200

        print("[PASS] Active session recovery verified.")

        result = service.presence_tick(
            user_id,
            session_id,
        )

        assert result["presence_created"]
        assert result["presence"]["status"] == "pending"

        presence_id = result["presence"]["id"]

        print("[PASS] Automatic presence creation verified.")

        result = service.presence_tick(
            user_id,
            session_id,
        )

        assert not result["presence_created"]
        assert result["presence"]["id"] == presence_id

        print("[PASS] Duplicate presence prevented.")

        try:

            service.session_duration(
                uuid4(),
                session_id,
            )

        except HTTPException as error:

            assert error.status_code == 404

        else:

            raise AssertionError(
                "Foreign session access allowed."
            )

        print("[PASS] Session ownership enforced.")

        recovery = service.recover_session(user_id)

        assert (
            recovery["pending_presence"]["id"]
            == presence_id
        )

        print("[PASS] Pending presence recovery verified.")

        print("[PASS] All 11 advanced tracking checks completed.")


if __name__ == "__main__":

    try:
        run_tests()
    finally:
        engine.dispose()
