"""Behavior analytics and adaptive planning intelligence."""

import json

from datetime import datetime, time, timedelta
from zoneinfo import ZoneInfo

from fastapi import HTTPException
from sqlalchemy import text

from app.services.ai_service import AIService


class IntelligenceService(AIService):

    MODEL_NAME = "bosla-behavior-engine"
    MODEL_VERSION = "1.0"

    def _metrics(self, user_id, start, end, timezone):

        summary = self.one(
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

                COALESCE(AVG(active_seconds), 0)
                    AS average_session_seconds,

                COALESCE(SUM(total_checks), 0)
                    AS total_presence_checks,

                COALESCE(SUM(confirmed_checks), 0)
                    AS confirmed_presence_checks

            FROM public.session_analytics

            WHERE user_id = :user_id
              AND started_at >= :start
              AND started_at < :end
              AND ended_at <= :end
            """,
            user_id=user_id,
            start=start,
            end=end,
        )

        daily = self.many(
            """
            SELECT

                DATE(
                    timezone(:timezone, started_at)
                ) AS activity_date,

                COUNT(*) AS sessions,

                SUM(active_seconds) AS active_seconds

            FROM public.session_analytics

            WHERE user_id = :user_id
              AND started_at >= :start
              AND started_at < :end
              AND ended_at <= :end

            GROUP BY 1
            ORDER BY 1
            """,
            user_id=user_id,
            start=start,
            end=end,
            timezone=timezone,
        )

        hourly = self.many(
            """
            SELECT

                EXTRACT(
                    HOUR FROM timezone(
                        :timezone,
                        started_at
                    )
                )::int AS hour,

                COUNT(*) AS sessions,

                SUM(active_seconds) AS active_seconds

            FROM public.session_analytics

            WHERE user_id = :user_id
              AND started_at >= :start
              AND started_at < :end
              AND ended_at <= :end

            GROUP BY 1
            ORDER BY active_seconds DESC, hour
            """,
            user_id=user_id,
            start=start,
            end=end,
            timezone=timezone,
        )

        activities = self.many(
            """
            SELECT
                activity_id,
                activity_name,
                COUNT(*) AS sessions,
                SUM(active_seconds) AS active_seconds

            FROM public.session_analytics

            WHERE user_id = :user_id
              AND started_at >= :start
              AND started_at < :end
              AND ended_at <= :end

            GROUP BY activity_id, activity_name

            ORDER BY active_seconds DESC, activity_id

            LIMIT 20
            """,
            user_id=user_id,
            start=start,
            end=end,
        )

        task_accuracy = self.many(
            """
            SELECT

                t.id AS task_id,
                t.title,
                t.estimated_duration_seconds,

                SUM(s.active_seconds)
                    AS actual_seconds

            FROM public.tasks AS t

            JOIN public.session_analytics AS s
                ON s.task_id = t.id
               AND s.user_id = t.user_id

            WHERE t.user_id = :user_id
              AND t.status = 'completed'
              AND t.estimated_duration_seconds > 0

            GROUP BY
                t.id,
                t.title,
                t.estimated_duration_seconds

            HAVING MIN(s.started_at) >= :start
               AND MAX(s.ended_at) <= :end

            ORDER BY t.id

            LIMIT 100
            """,
            user_id=user_id,
            start=start,
            end=end,
        )

        total = float(summary["total_seconds"])
        active = float(summary["active_seconds"])

        checks = int(summary["total_presence_checks"])
        confirmed = int(summary["confirmed_presence_checks"])

        estimated = sum(
            int(row["estimated_duration_seconds"])
            for row in task_accuracy
        )

        actual = sum(
            float(row["actual_seconds"])
            for row in task_accuracy
        )

        active_ratio = (
            round(active / total * 100, 2)
            if total else None
        )

        presence_ratio = (
            round(confirmed / checks * 100, 2)
            if checks else None
        )

        estimation_ratio = (
            round(actual / estimated, 2)
            if estimated else None
        )

        return {
            "summary": {
                **summary,
                "active_ratio_percent": active_ratio,
                "presence_confirmation_percent": presence_ratio,
                "task_estimation_ratio": estimation_ratio,
                "estimated_tasks": len(task_accuracy),
                "active_days": len(daily),
            },
            "daily": daily,
            "hourly": hourly,
            "activities": activities,
            "task_accuracy": task_accuracy,
        }

    def _insight(
        self,
        user_id,
        analysis_id,
        insight_type,
        title,
        description,
        severity,
        evidence,
    ):

        return self.one(
            """
            INSERT INTO public.ai_insights (
                user_id,
                analysis_run_id,
                insight_type,
                title,
                description,
                severity,
                evidence
            )
            VALUES (
                :user_id,
                :analysis_id,
                :insight_type,
                :title,
                :description,
                :severity,
                CAST(:evidence AS JSONB)
            )
            RETURNING *
            """,
            user_id=user_id,
            analysis_id=analysis_id,
            insight_type=insight_type,
            title=title,
            description=description,
            severity=severity,
            evidence=json.dumps(
                evidence,
                default=str,
            ),
        )

    def _recommend(
        self,
        user_id,
        insight_id,
        recommendation_type,
        title,
        description,
        priority,
        changes,
    ):

        return self.one(
            """
            INSERT INTO public.ai_recommendations (
                user_id,
                insight_id,
                recommendation_type,
                title,
                description,
                priority,
                suggested_changes
            )
            VALUES (
                :user_id,
                :insight_id,
                :recommendation_type,
                :title,
                :description,
                :priority,
                CAST(:changes AS JSONB)
            )
            RETURNING *
            """,
            user_id=user_id,
            insight_id=insight_id,
            recommendation_type=recommendation_type,
            title=title,
            description=description,
            priority=priority,
            changes=json.dumps(changes),
        )

    def analyze(self, user_id, request):

        try:

            self.db.execute(
                text("""
                    SELECT pg_advisory_xact_lock(
                        hashtextextended(:key, 0)
                    )
                """),
                {"key": f"behavior-analysis:{user_id}"},
            )

            preferences = self.preferences(user_id)

            if not preferences or not preferences["enabled"]:

                raise HTTPException(
                    status_code=403,
                    detail="AI analysis is disabled.",
                )

            tz = ZoneInfo(preferences["timezone"])

            if request.end_date > datetime.now(tz).date():

                raise HTTPException(
                    status_code=422,
                    detail="Cannot analyze future dates.",
                )

            start = datetime.combine(
                request.start_date,
                time.min,
                tzinfo=tz,
            )

            end = datetime.combine(
                request.end_date + timedelta(days=1),
                time.min,
                tzinfo=tz,
            )

            previous = self.one(
                """
                SELECT id
                FROM public.ai_analysis_runs

                WHERE user_id = :user_id
                  AND analysis_type = 'productivity_analysis'
                  AND model_name = :model
                  AND period_start = :start
                  AND period_end = :end
                  AND status = 'completed'
                  AND completed_at >= (
                      clock_timestamp()
                      - INTERVAL '5 minutes'
                  )

                ORDER BY completed_at DESC
                LIMIT 1
                """,
                user_id=user_id,
                model=self.MODEL_NAME,
                start=start,
                end=end,
            )

            if previous:

                raise HTTPException(
                    status_code=409,
                    detail="Analysis was recently generated.",
                )

            metrics = self._metrics(
                user_id,
                start,
                end,
                preferences["timezone"],
            )

            summary = metrics["summary"]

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
                    started_at,
                    input_summary
                )
                VALUES (
                    :user_id,
                    'productivity_analysis',
                    'processing',
                    :model,
                    :version,
                    :start,
                    :end,
                    clock_timestamp(),
                    CAST(:summary AS JSONB)
                )
                RETURNING *
                """,
                user_id=user_id,
                model=self.MODEL_NAME,
                version=self.MODEL_VERSION,
                start=start,
                end=end,
                summary=json.dumps(summary, default=str),
            )

            insights = []
            recommendations = []

            def add_insight(
                kind, title, description,
                severity, evidence,
            ):

                item = self._insight(
                    user_id,
                    analysis["id"],
                    kind,
                    title,
                    description,
                    severity,
                    evidence,
                )

                insights.append(item)

                return item

            def add_recommendation(
                insight, kind, title,
                description, priority, changes,
            ):

                item = self._recommend(
                    user_id,
                    insight["id"],
                    kind,
                    title,
                    description,
                    priority,
                    changes,
                )

                recommendations.append(item)

            if summary["total_sessions"] == 0:

                add_insight(
                    "time_usage",
                    "More tracking data needed",
                    "Record activities to build your time profile.",
                    "info",
                    {"total_sessions": 0},
                )

            else:

                hours = round(
                    float(summary["active_seconds"]) / 3600,
                    2,
                )

                add_insight(
                    "time_usage",
                    "Tracked activity summary",
                    f"You recorded {hours} active hours.",
                    "info",
                    summary,
                )

                ratio = summary["active_ratio_percent"]

                if (
                    summary["total_sessions"] >= 3
                    and ratio is not None
                    and ratio < 70
                ):

                    insight = add_insight(
                        "focus_pattern",
                        "Frequent interruptions",
                        "A significant share of tracked time "
                        "was spent paused.",
                        "warning",
                        {"active_ratio": ratio},
                    )

                    add_recommendation(
                        insight,
                        "focus_improvement",
                        "Try shorter focus sessions",
                        "Experiment with shorter focus blocks.",
                        "medium",
                        {
                            "preferred_focus_minutes": max(
                                15,
                                preferences["focus_minutes"] - 5,
                            ),
                        },
                    )

                if (
                    summary["active_days"] >= 3
                    and summary["total_sessions"] >= 5
                    and metrics["hourly"]
                ):

                    best = metrics["hourly"][0]

                    hour = best["hour"]

                    period = (
                        "morning" if 5 <= hour < 12
                        else "afternoon" if 12 <= hour < 17
                        else "evening" if 17 <= hour < 21
                        else "night"
                    )

                    insight = add_insight(
                        "behavior_pattern",
                        "Most active starting period",
                        f"Sessions beginning around {hour:02d}:00 "
                        "accounted for the most tracked active time.",
                        "info",
                        best,
                    )

                    if period != preferences["energy_period"]:

                        add_recommendation(
                            insight,
                            "schedule_change",
                            "Try your most active time period",
                            f"Consider planning tasks during {period}.",
                            "medium",
                            {
                                "preferred_energy_period": period,
                            },
                        )

                estimation = summary["task_estimation_ratio"]

                if (
                    summary["estimated_tasks"] >= 3
                    and estimation is not None
                    and estimation > 1.25
                ):

                    insight = add_insight(
                        "planning_accuracy",
                        "Tasks take longer than estimated",
                        "Completed tasks required more tracked "
                        "time than originally planned.",
                        "warning",
                        {"estimation_ratio": estimation},
                    )

                    add_recommendation(
                        insight,
                        "time_management",
                        "Increase planning buffer",
                        "Reserve more time for unexpected work.",
                        "high",
                        {
                            "planning_buffer_minutes": min(
                                120,
                                preferences["buffer_minutes"] + 15,
                            ),
                        },
                    )

            analysis = self.one(
                """
                UPDATE public.ai_analysis_runs

                SET status = 'completed',
                    completed_at = clock_timestamp()

                WHERE id = :id
                  AND user_id = :user_id

                RETURNING *
                """,
                id=analysis["id"],
                user_id=user_id,
            )

            self.db.commit()

            return {
                "engine": self.MODEL_NAME,
                "analysis": analysis,
                "metrics": metrics,
                "insights": insights,
                "recommendations": recommendations,
            }

        except Exception:

            self.db.rollback()
            raise


    def apply_recommendation(self, user_id, recommendation_id):

        try:

            recommendation = self.one(
                """
                SELECT *
                FROM public.ai_recommendations
                WHERE id = :id
                  AND user_id = :user_id
                FOR UPDATE
                """,
                id=recommendation_id,
                user_id=user_id,
            )

            if recommendation is None:

                raise HTTPException(
                    status_code=404,
                    detail="Recommendation not found.",
                )

            if recommendation["status"] != "accepted":

                raise HTTPException(
                    status_code=409,
                    detail="Recommendation must be accepted first.",
                )

            changes = recommendation["suggested_changes"] or {}

            allowed = {
                "preferred_focus_minutes",
                "preferred_energy_period",
                "planning_buffer_minutes",
            }

            if not changes or not set(changes).issubset(allowed):

                raise HTTPException(
                    status_code=409,
                    detail="Recommendation requires manual review.",
                )

            for key, value in changes.items():

                valid = False

                if key == "preferred_focus_minutes":
                    valid = type(value) is int and 15 <= value <= 120

                elif key == "planning_buffer_minutes":
                    valid = type(value) is int and 0 <= value <= 120

                elif key == "preferred_energy_period":
                    valid = value in (
                        "morning",
                        "afternoon",
                        "evening",
                        "night",
                        "flexible",
                    )

                if not valid:

                    raise HTTPException(
                        status_code=409,
                        detail="Invalid recommendation settings.",
                    )

            self.db.execute(
                text("""
                    INSERT INTO public.user_planning_preferences (
                        user_id
                    )
                    VALUES (:user_id)
                    ON CONFLICT (user_id) DO NOTHING
                """),
                {"user_id": user_id},
            )

            for key, value in changes.items():

                self.db.execute(
                    text(
                        "UPDATE public.user_planning_preferences "
                        f"SET {key} = :value "
                        "WHERE user_id = :user_id"
                    ),
                    {
                        "value": value,
                        "user_id": user_id,
                    },
                )

            result = self.one(
                """
                UPDATE public.ai_recommendations
                SET status = 'applied',
                    responded_at = clock_timestamp()
                WHERE id = :id
                  AND user_id = :user_id
                RETURNING *
                """,
                id=recommendation_id,
                user_id=user_id,
            )

            self.db.commit()

            return result

        except Exception:

            self.db.rollback()
            raise
