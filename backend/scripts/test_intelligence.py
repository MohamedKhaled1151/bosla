from datetime import datetime, timezone, timedelta
from uuid import uuid4

from fastapi import HTTPException
from sqlalchemy import create_engine, text
from sqlalchemy.orm import Session

from app.core.config import settings

from app.schemas.intelligence import BehaviorAnalysisRequest
from app.services.intelligence_service import IntelligenceService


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
            {"email": f"intelligence-{uuid4()}@example.com"},
        ).scalar_one()

        activity_id = db.execute(
            text("""
                INSERT INTO public.activities (
                    user_id,
                    name
                )
                VALUES (:user_id, 'Intelligence Test')
                RETURNING id
            """),
            {"user_id": user_id},
        ).scalar_one()

        now = datetime.now(timezone.utc)

        for day in range(1, 4):

            for hour in (8, 10):

                started = (
                    now.replace(
                        hour=hour,
                        minute=0,
                        second=0,
                        microsecond=0,
                    )
                    - timedelta(days=day)
                )

                db.execute(
                    text("""
                        INSERT INTO public.time_sessions (
                            user_id,
                            activity_id,
                            session_type,
                            status,
                            started_at,
                            ended_at
                        )
                        VALUES (
                            :user_id,
                            :activity_id,
                            'focus',
                            'completed',
                            :started_at,
                            :ended_at
                        )
                    """),
                    {
                        "user_id": user_id,
                        "activity_id": activity_id,
                        "started_at": started,
                        "ended_at": started + timedelta(hours=1),
                    },
                )

        db.commit()

        print("[PASS] Historical behavior data prepared.")

        service = IntelligenceService(db)

        request = BehaviorAnalysisRequest(
            start_date=now.date() - timedelta(days=7),
            end_date=now.date(),
        )

        result = service.analyze(user_id, request)

        assert result["analysis"]["status"] == "completed"

        print("[PASS] Behavior analysis completed.")

        summary = result["metrics"]["summary"]

        assert summary["total_sessions"] == 6

        print("[PASS] Session analytics verified.")

        assert float(summary["active_seconds"]) == 21600

        print("[PASS] Active duration analytics verified.")

        assert summary["active_days"] == 3

        print("[PASS] Daily behavior patterns verified.")

        assert len(result["metrics"]["hourly"]) == 2

        print("[PASS] Hourly activity patterns verified.")

        assert result["insights"]

        print("[PASS] Evidence-based insights generated.")

        recommendations = result["recommendations"]

        assert recommendations

        recommendation = next(
            item for item in recommendations
            if item["recommendation_type"] == "schedule_change"
        )

        print("[PASS] Adaptive recommendation generated.")

        recommendation_id = recommendation["id"]

        try:

            service.apply_recommendation(
                user_id,
                recommendation_id,
            )

        except HTTPException as error:

            assert error.status_code == 409

        else:

            raise AssertionError(
                "Unaccepted recommendation was applied."
            )

        print("[PASS] User approval required.")

        db.execute(
            text("""
                UPDATE public.ai_recommendations
                SET status = 'accepted',
                    responded_at = clock_timestamp()
                WHERE id = :id
                  AND user_id = :user_id
            """),
            {
                "id": recommendation_id,
                "user_id": user_id,
            },
        )

        db.commit()

        applied = service.apply_recommendation(
            user_id,
            recommendation_id,
        )

        assert applied["status"] == "applied"

        print("[PASS] Accepted recommendation applied.")

        preferences = service.preferences(user_id)

        assert preferences["energy_period"] == "morning"

        print("[PASS] Planning preferences adapted.")

        try:

            service.apply_recommendation(
                uuid4(),
                recommendation_id,
            )

        except HTTPException as error:

            assert error.status_code == 404

        else:

            raise AssertionError(
                "Foreign recommendation access allowed."
            )

        print("[PASS] Recommendation ownership enforced.")

        try:

            service.analyze(user_id, request)

        except HTTPException as error:

            assert error.status_code == 409

        else:

            raise AssertionError(
                "Duplicate recent analysis allowed."
            )

        print("[PASS] Duplicate recent analysis prevented.")

        print("[PASS] All 14 intelligence checks completed.")


if __name__ == "__main__":

    try:
        run_tests()
    finally:
        engine.dispose()
