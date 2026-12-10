from fastapi import HTTPException

from sqlalchemy.orm import Session

from app.repositories.profile_repository import (
    ProfileRepository,
)

class ProfileService:

    def __init__(self, db: Session):

        self.db = db
        self.repository = ProfileRepository(db)

    def get(self, table_name, user_id):

        result = self.repository.get(
            table_name,
            user_id,
        )

        if result is not None:
            return result

        defaults = {
            "user_profiles": {
                "first_name": None,
                "last_name": None,
                "avatar_url": None,
                "date_of_birth": None,
                "onboarding_completed": False,
            },
            "user_preferences": {
                "language": "en",
                "theme": "system",
                "timezone": "UTC",
                "notifications_enabled": True,
                "week_start_day": 6,
            },
            "user_planning_preferences": {
                "preferred_focus_minutes": 25,
                "preferred_break_minutes": 5,
                "daily_productive_minutes": 240,
                "planning_buffer_minutes": 30,
                "preferred_energy_period": "flexible",
                "ai_planning_enabled": True,
                "auto_adaptation_enabled": False,
            },
        }

        return {
            "user_id": user_id,
            **defaults[table_name],
        }

    def update(self, table_name, user_id, request):

        try:

            data = request.model_dump(
                exclude_unset=True
            )

            result = self.repository.upsert(
                table_name,
                user_id,
                data,
            )

            self.db.commit()

            return result

        except Exception:

            self.db.rollback()
            raise

    def initial_setup(self, user_id, request):

        try:

            profile_data = request.profile.model_dump(
                exclude_unset=True
            )

            profile_data["onboarding_completed"] = True

            profile = self.repository.upsert(
                "user_profiles",
                user_id,
                profile_data,
            )

            preferences = self.repository.upsert(
                "user_preferences",
                user_id,
                request.preferences.model_dump(
                    exclude_unset=True
                ),
            )

            planning = self.repository.upsert(
                "user_planning_preferences",
                user_id,
                request.planning_preferences.model_dump(
                    exclude_unset=True
                ),
            )

            self.db.commit()

            return {
                "message": "Initial setup completed",
                "profile": dict(profile),
                "preferences": dict(preferences),
                "planning_preferences": dict(planning),
            }

        except Exception:

            self.db.rollback()
            raise