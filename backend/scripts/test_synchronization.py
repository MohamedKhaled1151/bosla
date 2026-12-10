from uuid import uuid4
from datetime import datetime, timezone

from fastapi import HTTPException
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.core.config import settings

from app.schemas.synchronization import (
    TaskSyncRequest,
    SessionSyncRequest,
)

from app.services.synchronization_service import (
    SynchronizationService,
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

        service = SynchronizationService(db)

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
            {"email": f"sync-test-{uuid4()}@example.com"},
        ).scalar_one()

        activity_id = db.execute(
            text("""
                INSERT INTO public.activities (
                    user_id,
                    name
                )
                VALUES (:id, 'Sync Test')
                RETURNING id
            """),
            {"id": user_id},
        ).scalar_one()

        task = db.execute(
            text("""
                INSERT INTO public.tasks (
                    user_id,
                    title
                )
                VALUES (:id, 'Sync Task')
                RETURNING *
            """),
            {"id": user_id},
        ).mappings().one()

        devices = []

        for platform in ("android", "wear_os"):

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
                        :name,
                        :platform
                    )
                    RETURNING id
                """),
                {
                    "user_id": user_id,
                    "identifier": str(uuid4()),
                    "name": platform,
                    "platform": platform,
                },
            ).scalar_one()

            devices.append(device_id)

        db.commit()

        print("[PASS] Multi-device test environment prepared.")

        phone, watch = devices

        now = datetime.now(timezone.utc)

        request = TaskSyncRequest(
            operation_id=uuid4(),
            device_id=phone,
            task_id=task["id"],
            client_created_at=now,
            base_updated_at=task["updated_at"],
            status="completed",
        )

        result = service.execute(
            user_id,
            request,
            "task",
        )

        assert result["status"] == "completed"
        assert result["result"]["status"] == "completed"

        print("[PASS] Task synchronization completed.")

        replay = service.execute(
            user_id,
            request,
            "task",
        )

        assert replay["id"] == result["id"]

        print("[PASS] Duplicate operation safely replayed.")

        stale = request.model_copy(
            update={
                "operation_id": uuid4(),
                "device_id": watch,
                "status": "pending",
            }
        )

        result = service.execute(
            user_id,
            stale,
            "task",
        )

        assert result["status"] == "conflict"

        print("[PASS] Stale task modification rejected.")

        try:

            service.execute(
                uuid4(),
                request,
                "task",
            )

        except HTTPException as error:

            assert error.status_code == 404

        else:

            raise AssertionError("Foreign device accepted.")

        print("[PASS] Device ownership enforced.")

        start = SessionSyncRequest(
            operation_id=uuid4(),
            device_id=watch,
            client_created_at=now,
            action="start",
            activity_id=activity_id,
            session_type="stopwatch",
        )

        result = service.execute(
            user_id,
            start,
            "time_session",
        )

        assert result["status"] == "completed", result["error_message"]

        session = result["result"]

        assert session["status"] == "running"

        print("[PASS] Smartwatch session start.")

        replay = service.execute(
            user_id,
            start,
            "time_session",
        )

        assert replay["id"] == result["id"]

        print("[PASS] Duplicate session start prevented.")

        for action, expected in (
            ("pause", "paused"),
            ("resume", "running"),
            ("end", "completed"),
        ):

            command = SessionSyncRequest(
                operation_id=uuid4(),
                device_id=watch,
                client_created_at=datetime.now(timezone.utc),
                action=action,
                session_id=session["id"],
                base_updated_at=session["updated_at"],
            )

            result = service.execute(
                user_id,
                command,
                "time_session",
            )

            assert result["status"] == "completed", result["error_message"]

            session = result["result"]

            assert session["status"] == expected

            print(f"[PASS] Smartwatch session {action}.")

        last_synced = db.execute(
            text("""
                SELECT last_synced_at
                FROM public.devices
                WHERE id = :id
            """),
            {"id": watch},
        ).scalar_one()

        assert last_synced is not None

        print("[PASS] Device synchronization timestamp verified.")

        print("[PASS] All 12 synchronization checks completed.")


if __name__ == "__main__":

    try:
        run_tests()
    finally:
        engine.dispose()
