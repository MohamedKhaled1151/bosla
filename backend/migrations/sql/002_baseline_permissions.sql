-- Bosla Database Baseline Permissions
-- Version: 1.0.0

-- Application table permissions

GRANT SELECT, INSERT, UPDATE ON TABLE
    public.activities,
    public.ai_analysis_runs,
    public.ai_insights,
    public.ai_recommendations,
    public.categories,
    public.devices,
    public.goals,
    public.notification_deliveries,
    public.notifications,
    public.plan_items,
    public.plans,
    public.presence_checks,
    public.refresh_tokens,
    public.session_pauses,
    public.sync_operations,
    public.tasks,
    public.time_sessions,
    public.user_auth_providers,
    public.user_planning_preferences,
    public.user_preferences,
    public.user_profiles,
    public.user_routines,
    public.users
TO bosla_backend;


-- Immutable plan revision history

GRANT SELECT, INSERT ON TABLE
    public.plan_revisions
TO bosla_backend;


-- Allowed delete operations

GRANT DELETE ON TABLE
    public.ai_insights,
    public.ai_recommendations,
    public.devices,
    public.goals,
    public.notifications,
    public.plan_items,
    public.presence_checks,
    public.session_pauses,
    public.tasks,
    public.user_auth_providers,
    public.user_planning_preferences,
    public.user_preferences,
    public.user_profiles,
    public.user_routines
TO bosla_backend;


-- Analytics views

GRANT SELECT ON TABLE
    public.session_analytics,
    public.user_daily_analytics
TO bosla_backend;


-- Application functions

GRANT EXECUTE ON FUNCTION
    public.set_updated_at(),
    public.close_pending_presence_checks(),
    public.validate_pause_boundaries(),
    public.validate_plan_boundaries(),
    public.validate_plan_item_dates(),
    public.validate_presence_time(),
    public.validate_session_boundaries(),
    public.validate_session_task(),
    public.validate_task_activity()
TO bosla_backend;


-- Maintenance permissions

GRANT SELECT, DELETE ON TABLE
    public.refresh_tokens
TO bosla_maintenance;


-- Protect migration metadata

REVOKE ALL ON TABLE
    public.alembic_version
FROM PUBLIC, bosla_backend, bosla_maintenance;