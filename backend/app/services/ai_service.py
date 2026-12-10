from datetime import datetime, time, timedelta
from zoneinfo import ZoneInfo

from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.orm import Session


class AIService:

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

    def preferences(self, user_id):

        result = self.one(
            """
            SELECT
                COALESCE(p.timezone, 'UTC')
                    AS timezone,

                COALESCE(
                    pp.daily_productive_minutes, 240
                ) AS daily_minutes,

                COALESCE(
                    pp.preferred_focus_minutes, 25
                ) AS focus_minutes,

                COALESCE(
                    pp.preferred_break_minutes, 5
                ) AS break_minutes,

                COALESCE(
                    pp.planning_buffer_minutes, 30
                ) AS buffer_minutes,

                COALESCE(
                    pp.preferred_energy_period,
                    'flexible'
                ) AS energy_period,

                COALESCE(
                    pp.ai_planning_enabled, true
                ) AS enabled

            FROM public.users u

            LEFT JOIN public.user_preferences p
                ON p.user_id = u.id

            LEFT JOIN public.user_planning_preferences pp
                ON pp.user_id = u.id

            WHERE u.id = :user_id
            """,
            user_id=user_id,
        )

        return result

    def tasks(self, user_id):

        return self.many(
            """
            SELECT *

            FROM public.tasks

            WHERE user_id = :user_id
              AND status IN ('pending', 'in_progress')

            ORDER BY
                CASE priority
                    WHEN 'high' THEN 1
                    WHEN 'medium' THEN 2
                    ELSE 3
                END,
                due_at NULLS LAST,
                created_at,
                id
            """,
            user_id=user_id,
        )

    def busy_periods(self, user_id, day, tz):

        start = datetime.combine(
            day, time.min, tzinfo=tz
        )

        end = datetime.combine(
            day + timedelta(days=1),
            time.min,
            tzinfo=tz,
        )

        rows = self.many(
            """
            SELECT
                i.scheduled_start,
                i.scheduled_end

            FROM public.plan_items i

            JOIN public.plans p
                ON p.id = i.plan_id
               AND p.user_id = i.user_id

            WHERE i.user_id = :user_id
              AND i.status <> 'cancelled'
              AND p.status <> 'cancelled'
              AND i.scheduled_start < :end
              AND i.scheduled_end > :start
            """,
            user_id=user_id,
            start=start,
            end=end,
        )

        periods = [
            (
                row["scheduled_start"].astimezone(tz),
                row["scheduled_end"].astimezone(tz),
            )
            for row in rows
        ]

        routines = self.many(
            """
            SELECT *

            FROM public.user_routines

            WHERE user_id = :user_id
              AND is_active = true
              AND is_fixed = true
            """,
            user_id=user_id,
        )

        for routine_day in (
            day - timedelta(days=1),
            day,
        ):

            for routine in routines:

                if (
                    routine["day_of_week"]
                    != routine_day.weekday()
                ):
                    continue

                routine_start = datetime.combine(
                    routine_day,
                    routine["start_time"],
                    tzinfo=tz,
                )

                end_day = routine_day

                if routine["crosses_midnight"]:

                    end_day += timedelta(days=1)

                routine_end = datetime.combine(
                    end_day,
                    routine["end_time"],
                    tzinfo=tz,
                )

                if (
                    routine_start < end
                    and routine_end > start
                ):

                    periods.append(
                        (routine_start, routine_end)
                    )

        return sorted(periods)

    def find_slot(
        self,
        cursor,
        deadline,
        duration,
        periods,
    ):

        for busy_start, busy_end in periods:

            if busy_end <= cursor:
                continue

            if cursor + duration <= busy_start:
                break

            if cursor < busy_end:
                cursor = busy_end

        if cursor + duration > deadline:
            return None

        return cursor

    def generate_plan(self, user_id, request):

        try:

            self.db.execute(
                text("""
                    SELECT pg_advisory_xact_lock(
                        hashtextextended(:key, 0)
                    )
                """),
                {"key": f"ai-plan:{user_id}"},
            )

            preferences = self.preferences(user_id)

            if not preferences["enabled"]:

                raise HTTPException(
                    status_code=403,
                    detail="AI planning is disabled",
                )

            tz = ZoneInfo(
                preferences["timezone"]
            )

            now = datetime.now(tz)

            if request.start_date < now.date():

                raise HTTPException(
                    status_code=422,
                    detail="Cannot generate a plan in the past",
                )

            days = (
                7
                if request.plan_type == "weekly"
                else 1
            )

            end_date = (
                request.start_date
                + timedelta(days=days - 1)
            )

            period_start = datetime.combine(
                request.start_date,
                time.min,
                tzinfo=tz,
            )

            period_end = datetime.combine(
                end_date + timedelta(days=1),
                time.min,
                tzinfo=tz,
            )

            analysis = self.one(
                """
                INSERT INTO public.ai_analysis_runs (
                    user_id,
                    analysis_type,
                    status,
                    model_name,
                    model_version,
                    period_start,
                    period_end,
                    started_at
                )

                VALUES (
                    :user_id,
                    'plan_generation',
                    'processing',
                    'bosla-rule-engine',
                    '1.0',
                    :period_start,
                    :period_end,
                    clock_timestamp()
                )

                RETURNING *
                """,
                user_id=user_id,
                period_start=period_start,
                period_end=period_end,
            )

            plan = self.one(
                """
                INSERT INTO public.plans (
                    user_id,
                    title,
                    plan_type,
                    source,
                    status,
                    start_date,
                    end_date,
                    timezone,
                    ai_analysis_run_id
                )

                VALUES (
                    :user_id,
                    :title,
                    :plan_type,
                    'ai',
                    'draft',
                    :start_date,
                    :end_date,
                    :timezone,
                    :analysis_id
                )

                RETURNING *
                """,
                user_id=user_id,
                title=(
                    f"Bosla {request.plan_type.title()} Plan"
                ),
                plan_type=request.plan_type,
                start_date=request.start_date,
                end_date=end_date,
                timezone=preferences["timezone"],
                analysis_id=analysis["id"],
            )

            pending_tasks = self.tasks(user_id)

            scheduled = set()
            items = []

            start_hours = {
                "morning": 8,
                "afternoon": 12,
                "evening": 17,
                "night": 20,
                "flexible": 9,
            }

            start_hour = start_hours[
                preferences["energy_period"]
            ]

            for index in range(days):

                day = (
                    request.start_date
                    + timedelta(days=index)
                )

                capacity = max(
                    0,
                    preferences["daily_minutes"]
                    - preferences["buffer_minutes"],
                )

                cursor = datetime.combine(
                    day,
                    time(start_hour),
                    tzinfo=tz,
                )

                if day == now.date():
                    cursor = max(cursor, now)

                deadline = datetime.combine(
                    day + timedelta(days=1),
                    time.min,
                    tzinfo=tz,
                )

                periods = self.busy_periods(
                    user_id, day, tz
                )

                for task in pending_tasks:

                    if task["id"] in scheduled:
                        continue

                    seconds = (
                        task["estimated_duration_seconds"]
                        or preferences["focus_minutes"] * 60
                    )

                    minutes = (seconds + 59) // 60

                    if minutes > capacity:
                        continue

                    duration = timedelta(
                        seconds=seconds
                    )

                    slot = self.find_slot(
                        cursor,
                        deadline,
                        duration,
                        periods,
                    )

                    if slot is None:
                        continue

                    slot_end = slot + duration

                    item = self.one(
                        """
                        INSERT INTO public.plan_items (
                            user_id,
                            plan_id,
                            activity_id,
                            task_id,
                            title,
                            item_type,
                            scheduled_start,
                            scheduled_end,
                            priority
                        )

                        VALUES (
                            :user_id,
                            :plan_id,
                            :activity_id,
                            :task_id,
                            :title,
                            'task',
                            :scheduled_start,
                            :scheduled_end,
                            :priority
                        )

                        RETURNING *
                        """,
                        user_id=user_id,
                        plan_id=plan["id"],
                        activity_id=task["activity_id"],
                        task_id=task["id"],
                        title=task["title"],
                        scheduled_start=slot,
                        scheduled_end=slot_end,
                        priority=task["priority"],
                    )

                    items.append(item)
                    scheduled.add(task["id"])

                    capacity -= minutes

                    cursor = (
                        slot_end
                        + timedelta(
                            minutes=preferences[
                                "break_minutes"
                            ]
                        )
                    )

            unscheduled = [
                {
                    "id": task["id"],
                    "title": task["title"],
                }
                for task in pending_tasks
                if task["id"] not in scheduled
            ]

            self.db.execute(
                text("""
                    UPDATE public.ai_analysis_runs

                    SET
                        status = 'completed',
                        completed_at = clock_timestamp()

                    WHERE id = :id
                      AND user_id = :user_id
                """),
                {
                    "id": analysis["id"],
                    "user_id": user_id,
                },
            )

            if unscheduled:

                insight = self.one(
                    """
                    INSERT INTO public.ai_insights (
                        user_id,
                        analysis_run_id,
                        insight_type,
                        title,
                        description,
                        severity
                    )

                    VALUES (
                        :user_id,
                        :analysis_id,
                        'planning_accuracy',
                        'Insufficient planning capacity',
                        :description,
                        'warning'
                    )

                    RETURNING *
                    """,
                    user_id=user_id,
                    analysis_id=analysis["id"],
                    description=(
                        f"{len(unscheduled)} tasks "
                        "could not fit into the plan."
                    ),
                )

                self.one(
                    """
                    INSERT INTO public.ai_recommendations (
                        user_id,
                        insight_id,
                        recommendation_type,
                        title,
                        description,
                        priority
                    )

                    VALUES (
                        :user_id,
                        :insight_id,
                        'time_management',
                        'Review task workload',
                        'Reduce or redistribute tasks.',
                        'high'
                    )

                    RETURNING *
                    """,
                    user_id=user_id,
                    insight_id=insight["id"],
                )

            self.db.commit()

            return {
                "engine": "bosla-rule-engine",
                "plan": plan,
                "items": items,
                "scheduled_tasks": len(scheduled),
                "unscheduled_tasks": unscheduled,
            }

        except DBAPIError as error:

            self.db.rollback()

            if getattr(
                error.orig, "sqlstate", None
            ) in {
                "23503",
                "23505",
                "23514",
                "23P01",
                "P0001",
                "40P01",
                "40001",
            }:

                raise HTTPException(
                    status_code=409,
                    detail="Planning data conflict",
                ) from error

            raise

        except Exception:

            self.db.rollback()
            raise

    def insights(self, user_id):

        return self.many(
            """
            SELECT *

            FROM public.ai_insights

            WHERE user_id = :user_id

            ORDER BY created_at DESC, id

            LIMIT 100
            """,
            user_id=user_id,
        )

    def recommendations(self, user_id):

        return self.many(
            """
            SELECT *

            FROM public.ai_recommendations

            WHERE user_id = :user_id

            ORDER BY created_at DESC, id

            LIMIT 100
            """,
            user_id=user_id,
        )

    def respond(
        self, user_id, recommendation_id, request
    ):

        try:

            result = self.one(
                """
                UPDATE public.ai_recommendations

                SET
                    status = :status,
                    responded_at = clock_timestamp()

                WHERE id = :id
                  AND user_id = :user_id
                  AND status = 'pending'

                RETURNING *
                """,
                id=recommendation_id,
                user_id=user_id,
                status=request.status,
            )

            if result is None:

                raise HTTPException(
                    status_code=404,
                    detail="Pending recommendation not found",
                )

            self.db.commit()

            return result

        except Exception:

            self.db.rollback()
            raise

    def analysis_history(self, user_id):

        return self.many(
            """
            SELECT *

            FROM public.ai_analysis_runs

            WHERE user_id = :user_id

            ORDER BY created_at DESC, id

            LIMIT 100
            """,
            user_id=user_id,
        )