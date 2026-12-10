from datetime import date, datetime, time
from datetime import timedelta, timezone
from zoneinfo import ZoneInfo

from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session


class DashboardService:

    def __init__(self, db: Session):
        self.db = db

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

    def user_timezone(self, user_id):

        row = self.one(
            """
            SELECT timezone
            FROM public.user_preferences
            WHERE user_id = :user_id
            """,
            user_id=user_id,
        )

        return row["timezone"] if row else "UTC"

    def today(self, user_id):

        tz = ZoneInfo(
            self.user_timezone(user_id)
        )

        return datetime.now(tz).date()

    def day_bounds(self, user_id, day):

        tz = ZoneInfo(
            self.user_timezone(user_id)
        )

        start = datetime.combine(
            day,
            time.min,
            tzinfo=tz,
        )

        end = datetime.combine(
            day + timedelta(days=1),
            time.min,
            tzinfo=tz,
        )

        return start, end

    def daily(self, user_id, day):

        result = self.one(
            """
            SELECT *
            FROM public.user_daily_analytics
            WHERE user_id = :user_id
              AND activity_date = :day
            """,
            user_id=user_id,
            day=day,
        )

        if result is None:

            result = {
                "user_id": user_id,
                "activity_date": day,
                "total_sessions": 0,
                "total_activities": 0,
                "total_seconds": 0,
                "paused_seconds": 0,
                "active_seconds": 0,
                "total_presence_checks": 0,
                "confirmed_presence_checks": 0,
            }

        return result

    def validate_period(self, start, end):

        if end < start:

            raise HTTPException(
                status_code=422,
                detail="Invalid date range",
            )

        if (end - start).days > 366:

            raise HTTPException(
                status_code=422,
                detail="Date range is too large",
            )

    def history(self, user_id, start, end):

        self.validate_period(start, end)

        rows = self.many(
            """
            SELECT *
            FROM public.user_daily_analytics
            WHERE user_id = :user_id
              AND activity_date BETWEEN :start AND :end
            ORDER BY activity_date
            """,
            user_id=user_id,
            start=start,
            end=end,
        )

        indexed = {
            row["activity_date"]: row
            for row in rows
        }

        result = []
        current = start

        while current <= end:

            row = indexed.get(current)

            if row is None:

                row = {
                    "user_id": user_id,
                    "activity_date": current,
                    "total_sessions": 0,
                    "total_activities": 0,
                    "total_seconds": 0,
                    "paused_seconds": 0,
                    "active_seconds": 0,
                    "total_presence_checks": 0,
                    "confirmed_presence_checks": 0,
                }

            result.append(row)

            current += timedelta(days=1)

        return result

    def summary(self, user_id, start, end):

        self.validate_period(start, end)

        return self.one(
            """
            SELECT

                COUNT(*) AS total_sessions,

                COUNT(DISTINCT activity_id)
                    AS total_activities,

                COALESCE(SUM(total_seconds), 0)
                    AS total_seconds,

                COALESCE(SUM(paused_seconds), 0)
                    AS paused_seconds,

                COALESCE(SUM(active_seconds), 0)
                    AS active_seconds,

                COALESCE(SUM(total_checks), 0)
                    AS total_presence_checks,

                COALESCE(SUM(confirmed_checks), 0)
                    AS confirmed_presence_checks

            FROM public.session_analytics

            WHERE user_id = :user_id

              AND (
                  started_at AT TIME ZONE :timezone
              )::date BETWEEN :start AND :end
            """,
            user_id=user_id,
            start=start,
            end=end,
            timezone=self.user_timezone(user_id),
        )

    def activity_breakdown(
        self, user_id, start, end
    ):

        self.validate_period(start, end)

        return self.many(
            """
            SELECT
                activity_id,
                activity_name,
                COUNT(*) AS total_sessions,
                SUM(total_seconds) AS total_seconds,
                SUM(paused_seconds) AS paused_seconds,
                SUM(active_seconds) AS active_seconds

            FROM public.session_analytics

            WHERE user_id = :user_id

              AND (
                  started_at AT TIME ZONE :timezone
              )::date BETWEEN :start AND :end

            GROUP BY activity_id, activity_name

            ORDER BY active_seconds DESC
            """,
            user_id=user_id,
            start=start,
            end=end,
            timezone=self.user_timezone(user_id),
        )

    def home(self, user_id):

        today = self.today(user_id)

        start, end = self.day_bounds(
            user_id, today
        )

        profile = self.one(
            """
            SELECT
                first_name,
                last_name,
                avatar_url,
                onboarding_completed
            FROM public.user_profiles
            WHERE user_id = :user_id
            """,
            user_id=user_id,
        )

        preferences = self.one(
            """
            SELECT daily_productive_minutes
            FROM public.user_planning_preferences
            WHERE user_id = :user_id
            """,
            user_id=user_id,
        )

        target_minutes = (
            preferences["daily_productive_minutes"]
            if preferences else 240
        )

        analytics = self.daily(
            user_id, today
        )

        active_seconds = float(
            analytics["active_seconds"]
        )

        target_seconds = target_minutes * 60

        progress = (
            round(
                active_seconds / target_seconds * 100,
                2,
            )
            if target_seconds > 0 else None
        )

        active_session = self.one(
            """
            SELECT
                s.*,
                a.name AS activity_name

            FROM public.time_sessions s

            JOIN public.activities a
                ON a.id = s.activity_id
               AND a.user_id = s.user_id

            WHERE s.user_id = :user_id
              AND s.status IN ('running', 'paused')

            LIMIT 1
            """,
            user_id=user_id,
        )

        tasks = self.many(
            """
            SELECT *
            FROM public.tasks
            WHERE user_id = :user_id
              AND status IN ('pending', 'in_progress')
              AND due_at < :end
            ORDER BY due_at
            LIMIT 20
            """,
            user_id=user_id,
            end=end,
        )

        goals = self.many(
            """
            SELECT *
            FROM public.goals
            WHERE user_id = :user_id
              AND status = 'active'
            ORDER BY created_at DESC
            LIMIT 10
            """,
            user_id=user_id,
        )

        timeline = self.many(
            """
            SELECT i.*

            FROM public.plan_items i

            JOIN public.plans p
                ON p.id = i.plan_id
               AND p.user_id = i.user_id

            WHERE i.user_id = :user_id
              AND i.scheduled_start < :end
              AND i.scheduled_end > :start
              AND i.status <> 'cancelled'
              AND p.status <> 'cancelled'

            ORDER BY i.scheduled_start
            """,
            user_id=user_id,
            start=start,
            end=end,
        )

        notifications = self.one(
            """
            SELECT COUNT(*) AS unread_count

            FROM public.notifications

            WHERE user_id = :user_id
              AND read_at IS NULL
              AND scheduled_at <= CURRENT_TIMESTAMP
            """,
            user_id=user_id,
        )

        return {
            "date": today,
            "timezone": self.user_timezone(user_id),
            "profile": profile,
            "analytics": analytics,
            "daily_target_minutes": target_minutes,
            "daily_progress_percentage": progress,
            "active_session": active_session,
            "due_tasks": tasks,
            "active_goals": goals,
            "timeline": timeline,
            "unread_notifications": (
                notifications["unread_count"]
            ),
        }