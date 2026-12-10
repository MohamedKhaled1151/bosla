--
-- PostgreSQL database dump
--

\restrict INLIKSZVqvcgmoIHtgfSx2aJ0qhv6Y5nUCMLuC0riRI3cCbDMPuWEvH59Upkguk

-- Dumped from database version 19.0
-- Dumped by pg_dump version 19.0

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: btree_gist; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA public;


--
-- Name: EXTENSION btree_gist; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION btree_gist IS 'support for indexing common datatypes in GiST';


--
-- Name: close_pending_presence_checks(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.close_pending_presence_checks() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public'
    AS $$

BEGIN

    UPDATE public.presence_checks

    SET status = CASE

        WHEN expires_at <= NEW.ended_at
            THEN 'expired'

        ELSE 'cancelled'

    END

    WHERE session_id = NEW.id
      AND status = 'pending';

    RETURN NEW;

END;

$$;


--
-- Name: set_updated_at(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.set_updated_at() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public'
    AS $$

BEGIN

    NEW.updated_at = CURRENT_TIMESTAMP;

    RETURN NEW;

END;

$$;


--
-- Name: validate_pause_boundaries(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_pause_boundaries() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public'
    AS $$

DECLARE
    session_start TIMESTAMPTZ;
    session_end TIMESTAMPTZ;

BEGIN

    SELECT started_at, ended_at
    INTO session_start, session_end
    FROM time_sessions
    WHERE id = NEW.session_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Session does not exist';
    END IF;

    IF NEW.paused_at < session_start THEN
        RAISE EXCEPTION
            'Pause cannot start before the session';
    END IF;

    IF session_end IS NOT NULL THEN

        IF NEW.resumed_at IS NULL
            OR NEW.paused_at > session_end
            OR NEW.resumed_at > session_end THEN

            RAISE EXCEPTION
                'Pause must be within session boundaries';

        END IF;

    END IF;

    RETURN NEW;

END;

$$;


--
-- Name: validate_plan_boundaries(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_plan_boundaries() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE

    allowed_start TIMESTAMPTZ;
    allowed_end TIMESTAMPTZ;

BEGIN

    allowed_start :=
        NEW.start_date::TIMESTAMP
        AT TIME ZONE NEW.timezone;

    allowed_end :=
        (NEW.end_date + 1)::TIMESTAMP
        AT TIME ZONE NEW.timezone;

    IF EXISTS (

        SELECT 1

        FROM public.plan_items

        WHERE plan_id = OLD.id
            AND user_id = OLD.user_id

            AND (
                scheduled_start < allowed_start
                OR scheduled_end > allowed_end
            )

    ) THEN

        RAISE EXCEPTION
            'Plan boundaries conflict with existing plan items';

    END IF;

    RETURN NEW;

END;
$$;


--
-- Name: validate_plan_item_dates(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_plan_item_dates() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public'
    AS $$
DECLARE

    plan_start DATE;
    plan_end DATE;
    plan_timezone VARCHAR(100);

    allowed_start TIMESTAMPTZ;
    allowed_end TIMESTAMPTZ;

BEGIN

    SELECT start_date, end_date, timezone

    INTO plan_start, plan_end, plan_timezone

    FROM public.plans

    WHERE id = NEW.plan_id
        AND user_id = NEW.user_id

    FOR SHARE;

    IF NOT FOUND THEN

        RAISE EXCEPTION
            'Referenced plan does not exist'
            USING ERRCODE = '23503',
                  CONSTRAINT = 'plan_items_plan_fk';

    END IF;

    allowed_start :=
        plan_start::TIMESTAMP
        AT TIME ZONE plan_timezone;

    allowed_end :=
        (plan_end + 1)::TIMESTAMP
        AT TIME ZONE plan_timezone;

    IF NEW.scheduled_start < allowed_start
        OR NEW.scheduled_end > allowed_end
    THEN

        RAISE EXCEPTION
            'Plan item is outside the plan date range';

    END IF;

    RETURN NEW;

END;
$$;


--
-- Name: validate_presence_time(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_presence_time() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public'
    AS $$

DECLARE

    session_start TIMESTAMPTZ;
    session_end TIMESTAMPTZ;
    validation_time TIMESTAMPTZ;

BEGIN

    -- 01. Protect initial request state

    IF TG_OP = 'INSERT' THEN

        IF NEW.status IS DISTINCT FROM 'pending' THEN

            RAISE EXCEPTION
                'New presence request must start as pending';

        END IF;

    END IF;

    -- 02. Protect existing request data

    IF TG_OP = 'UPDATE' THEN

        IF NEW.session_id IS DISTINCT FROM OLD.session_id
           OR NEW.id IS DISTINCT FROM OLD.id THEN

            RAISE EXCEPTION
                'Presence request identity cannot be changed';

        END IF;

        IF OLD.status <> 'pending'
           AND NEW IS DISTINCT FROM OLD THEN

            RAISE EXCEPTION
                'Closed presence request cannot be modified';

        END IF;

        IF NEW.requested_at IS DISTINCT FROM OLD.requested_at
           OR NEW.expires_at IS DISTINCT FROM OLD.expires_at
           OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN

            RAISE EXCEPTION
                'Presence request timestamps cannot be changed';

        END IF;

    END IF;

    -- 03. Lock parent session

    SELECT started_at, ended_at

    INTO session_start, session_end

    FROM public.time_sessions

    WHERE id = NEW.session_id

    FOR UPDATE;

    -- 04. Validate parent session

    IF NOT FOUND THEN

        RAISE EXCEPTION
            USING
                MESSAGE = 'Referenced session does not exist',
                ERRCODE = '23503',
                CONSTRAINT = 'presence_session_fk';

    END IF;

    -- 05. Validate session start

    IF NEW.requested_at < session_start THEN

        RAISE EXCEPTION
            'Presence check cannot start before session';

    END IF;

    -- 06. Validate session end

    IF session_end IS NOT NULL AND (

        NEW.requested_at > session_end

        OR NEW.responded_at > session_end

    ) THEN

        RAISE EXCEPTION
            'Presence check cannot occur after session';

    END IF;

    -- 07. Protect ended sessions

    IF session_end IS NOT NULL
       AND NEW.status = 'pending' THEN

        RAISE EXCEPTION
            'Ended session cannot contain pending presence requests';

    END IF;

    -- 08. Validate cancellation

    IF NEW.status = 'cancelled' THEN

        IF session_end IS NULL THEN

            RAISE EXCEPTION
                'Presence request cannot be cancelled before session ends';

        END IF;

        IF NEW.expires_at <= session_end THEN

            RAISE EXCEPTION
                'Expired presence request cannot be cancelled';

        END IF;

    END IF;

    -- 09. Prevent premature expiration

    IF NEW.status = 'expired' THEN

        validation_time := clock_timestamp();

        IF session_end IS NOT NULL THEN

            validation_time := LEAST(
                validation_time,
                session_end
            );

        END IF;

        IF NEW.expires_at > validation_time THEN

            RAISE EXCEPTION
                'Presence request cannot expire before its deadline';

        END IF;

    END IF;

    RETURN NEW;

END;

$$;


--
-- Name: validate_session_boundaries(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_session_boundaries() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public'
    AS $$

BEGIN

    -- Preserve existing pause protection

    IF EXISTS (

        SELECT 1

        FROM public.session_pauses p

        WHERE p.session_id = NEW.id

        AND (

            p.paused_at < NEW.started_at

            OR (

                NEW.ended_at IS NOT NULL

                AND (
                    p.resumed_at IS NULL
                    OR p.paused_at > NEW.ended_at
                    OR p.resumed_at > NEW.ended_at
                )

            )

        )

    ) THEN

        RAISE EXCEPTION
            'Session boundaries conflict with existing pauses';

    END IF;

    -- Add presence check protection

    IF EXISTS (

        SELECT 1

        FROM public.presence_checks p

        WHERE p.session_id = NEW.id

        AND (

            p.requested_at < NEW.started_at

            OR (

                NEW.ended_at IS NOT NULL

                AND (
                    p.requested_at > NEW.ended_at
                    OR p.responded_at > NEW.ended_at
                )

            )

        )

    ) THEN

        RAISE EXCEPTION
            'Session boundaries conflict with existing presence checks';

    END IF;

    RETURN NEW;

END;

$$;


--
-- Name: validate_session_task(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_session_task() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public'
    AS $$

DECLARE

    task_activity UUID;

BEGIN

    IF NEW.task_id IS NOT NULL THEN

        SELECT activity_id

        INTO task_activity

        FROM public.tasks

        WHERE id = NEW.task_id
          AND user_id = NEW.user_id

        FOR SHARE;


        IF NOT FOUND THEN

            RAISE EXCEPTION
                'Referenced task does not exist'

            USING ERRCODE = '23503',
                  CONSTRAINT = 'sessions_task_fk';

        END IF;


        IF task_activity IS NOT NULL

            AND task_activity
                IS DISTINCT FROM NEW.activity_id

        THEN

            RAISE EXCEPTION
                'Session activity does not match task activity';

        END IF;

    END IF;

    RETURN NEW;

END;

$$;


--
-- Name: validate_task_activity(); Type: FUNCTION; Schema: public; Owner: -
--

CREATE FUNCTION public.validate_task_activity() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public'
    AS $$

BEGIN

    IF NEW.activity_id IS NOT NULL THEN

        IF EXISTS (

            SELECT 1

            FROM public.time_sessions

            WHERE task_id = OLD.id
              AND user_id = OLD.user_id

              AND activity_id
                  IS DISTINCT FROM NEW.activity_id

        ) THEN

            RAISE EXCEPTION
                'Task activity conflicts with existing sessions';

        END IF;

    END IF;

    RETURN NEW;

END;

$$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: activities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.activities (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    category_id uuid,
    name character varying(150) NOT NULL,
    description text,
    color character varying(7) DEFAULT '#64748B'::character varying NOT NULL,
    icon character varying(100),
    is_archived boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT activities_color_check CHECK (((color)::text ~ '^#[0-9A-Fa-f]{6}$'::text)),
    CONSTRAINT activities_name_check CHECK ((TRIM(BOTH FROM name) <> ''::text))
);


--
-- Name: ai_analysis_runs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_analysis_runs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    analysis_type character varying(30) NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    model_name character varying(100),
    model_version character varying(100),
    period_start timestamp with time zone NOT NULL,
    period_end timestamp with time zone NOT NULL,
    input_summary jsonb DEFAULT '{}'::jsonb NOT NULL,
    error_message text,
    started_at timestamp with time zone,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT ai_runs_period_check CHECK ((period_end > period_start)),
    CONSTRAINT ai_runs_status_check CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('processing'::character varying)::text, ('completed'::character varying)::text, ('failed'::character varying)::text]))),
    CONSTRAINT ai_runs_type_check CHECK (((analysis_type)::text = ANY (ARRAY[('daily_analysis'::character varying)::text, ('weekly_analysis'::character varying)::text, ('monthly_analysis'::character varying)::text, ('productivity_analysis'::character varying)::text, ('plan_generation'::character varying)::text, ('plan_adaptation'::character varying)::text])))
);


--
-- Name: ai_insights; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_insights (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    analysis_run_id uuid NOT NULL,
    insight_type character varying(30) NOT NULL,
    title character varying(200) NOT NULL,
    description text NOT NULL,
    severity character varying(10) DEFAULT 'info'::character varying NOT NULL,
    evidence jsonb DEFAULT '{}'::jsonb NOT NULL,
    is_read boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT insights_severity_check CHECK (((severity)::text = ANY (ARRAY[('info'::character varying)::text, ('positive'::character varying)::text, ('warning'::character varying)::text]))),
    CONSTRAINT insights_type_check CHECK (((insight_type)::text = ANY (ARRAY[('time_usage'::character varying)::text, ('focus_pattern'::character varying)::text, ('productivity'::character varying)::text, ('behavior_pattern'::character varying)::text, ('planning_accuracy'::character varying)::text, ('goal_progress'::character varying)::text])))
);


--
-- Name: ai_recommendations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.ai_recommendations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    insight_id uuid NOT NULL,
    recommendation_type character varying(30) NOT NULL,
    title character varying(200) NOT NULL,
    description text NOT NULL,
    priority character varying(10) DEFAULT 'medium'::character varying NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    suggested_changes jsonb DEFAULT '{}'::jsonb NOT NULL,
    responded_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT recommendations_priority_check CHECK (((priority)::text = ANY (ARRAY[('low'::character varying)::text, ('medium'::character varying)::text, ('high'::character varying)::text]))),
    CONSTRAINT recommendations_status_check CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('accepted'::character varying)::text, ('rejected'::character varying)::text, ('applied'::character varying)::text, ('expired'::character varying)::text]))),
    CONSTRAINT recommendations_type_check CHECK (((recommendation_type)::text = ANY (ARRAY[('schedule_change'::character varying)::text, ('focus_improvement'::character varying)::text, ('break_adjustment'::character varying)::text, ('goal_adjustment'::character varying)::text, ('time_management'::character varying)::text, ('habit_improvement'::character varying)::text])))
);


--
-- Name: categories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.categories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    name character varying(100) NOT NULL,
    description text,
    color character varying(7) DEFAULT '#64748B'::character varying NOT NULL,
    icon character varying(100),
    is_archived boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT categories_color_check CHECK (((color)::text ~ '^#[0-9A-Fa-f]{6}$'::text)),
    CONSTRAINT categories_name_check CHECK ((TRIM(BOTH FROM name) <> ''::text))
);


--
-- Name: devices; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.devices (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    device_identifier character varying(255) NOT NULL,
    device_name character varying(150),
    platform character varying(20) NOT NULL,
    os_version character varying(50),
    app_version character varying(50),
    push_token text,
    is_active boolean DEFAULT true NOT NULL,
    last_seen_at timestamp with time zone,
    last_synced_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT devices_platform_check CHECK (((platform)::text = ANY (ARRAY[('android'::character varying)::text, ('ios'::character varying)::text, ('windows'::character varying)::text, ('macos'::character varying)::text, ('linux'::character varying)::text, ('web'::character varying)::text, ('wear_os'::character varying)::text, ('watchos'::character varying)::text])))
);


--
-- Name: goals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.goals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    title character varying(200) NOT NULL,
    description text,
    status character varying(20) DEFAULT 'active'::character varying NOT NULL,
    priority character varying(10) DEFAULT 'medium'::character varying NOT NULL,
    target_date date,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT goals_completion_check CHECK (((((status)::text = 'completed'::text) AND (completed_at IS NOT NULL)) OR (((status)::text <> 'completed'::text) AND (completed_at IS NULL)))),
    CONSTRAINT goals_priority_check CHECK (((priority)::text = ANY (ARRAY[('low'::character varying)::text, ('medium'::character varying)::text, ('high'::character varying)::text]))),
    CONSTRAINT goals_status_check CHECK (((status)::text = ANY (ARRAY[('active'::character varying)::text, ('paused'::character varying)::text, ('completed'::character varying)::text, ('cancelled'::character varying)::text]))),
    CONSTRAINT goals_title_check CHECK ((TRIM(BOTH FROM title) <> ''::text))
);


--
-- Name: notification_deliveries; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notification_deliveries (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    notification_id uuid NOT NULL,
    device_id uuid NOT NULL,
    channel character varying(20) DEFAULT 'push'::character varying NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    provider_message_id text,
    error_message text,
    sent_at timestamp with time zone,
    delivered_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT deliveries_attempts_check CHECK ((attempts >= 0)),
    CONSTRAINT deliveries_channel_check CHECK (((channel)::text = ANY (ARRAY[('push'::character varying)::text, ('in_app'::character varying)::text]))),
    CONSTRAINT deliveries_status_check CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('sent'::character varying)::text, ('delivered'::character varying)::text, ('failed'::character varying)::text])))
);


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    notification_type character varying(30) NOT NULL,
    title character varying(200) NOT NULL,
    message text NOT NULL,
    priority character varying(10) DEFAULT 'normal'::character varying NOT NULL,
    data jsonb DEFAULT '{}'::jsonb NOT NULL,
    scheduled_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    read_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT notifications_priority_check CHECK (((priority)::text = ANY (ARRAY[('low'::character varying)::text, ('normal'::character varying)::text, ('high'::character varying)::text]))),
    CONSTRAINT notifications_type_check CHECK (((notification_type)::text = ANY (ARRAY[('task_reminder'::character varying)::text, ('plan_reminder'::character varying)::text, ('presence_check'::character varying)::text, ('focus_completed'::character varying)::text, ('goal_reminder'::character varying)::text, ('ai_insight'::character varying)::text, ('ai_recommendation'::character varying)::text, ('system'::character varying)::text])))
);


--
-- Name: plan_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.plan_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    plan_id uuid NOT NULL,
    activity_id uuid,
    task_id uuid,
    title character varying(200) NOT NULL,
    description text,
    item_type character varying(20) DEFAULT 'activity'::character varying NOT NULL,
    scheduled_start timestamp with time zone NOT NULL,
    scheduled_end timestamp with time zone NOT NULL,
    status character varying(20) DEFAULT 'scheduled'::character varying NOT NULL,
    priority character varying(10) DEFAULT 'medium'::character varying NOT NULL,
    is_fixed boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT plan_items_priority_check CHECK (((priority)::text = ANY (ARRAY[('low'::character varying)::text, ('medium'::character varying)::text, ('high'::character varying)::text]))),
    CONSTRAINT plan_items_status_check CHECK (((status)::text = ANY (ARRAY[('scheduled'::character varying)::text, ('in_progress'::character varying)::text, ('completed'::character varying)::text, ('skipped'::character varying)::text, ('cancelled'::character varying)::text]))),
    CONSTRAINT plan_items_time_check CHECK ((scheduled_end > scheduled_start)),
    CONSTRAINT plan_items_title_check CHECK ((TRIM(BOTH FROM title) <> ''::text)),
    CONSTRAINT plan_items_type_check CHECK (((item_type)::text = ANY (ARRAY[('activity'::character varying)::text, ('task'::character varying)::text, ('event'::character varying)::text, ('break'::character varying)::text])))
);


--
-- Name: plan_revisions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.plan_revisions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    plan_id uuid NOT NULL,
    ai_analysis_run_id uuid,
    version_number integer NOT NULL,
    change_source character varying(20) NOT NULL,
    change_reason text,
    previous_snapshot jsonb NOT NULL,
    new_snapshot jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT revisions_source_check CHECK (((change_source)::text = ANY (ARRAY[('manual'::character varying)::text, ('ai'::character varying)::text, ('system'::character varying)::text]))),
    CONSTRAINT revisions_version_check CHECK ((version_number > 0))
);


--
-- Name: plans; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.plans (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    title character varying(200) NOT NULL,
    description text,
    plan_type character varying(20) DEFAULT 'daily'::character varying NOT NULL,
    source character varying(20) DEFAULT 'manual'::character varying NOT NULL,
    status character varying(20) DEFAULT 'draft'::character varying NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    timezone character varying(100) DEFAULT 'UTC'::character varying NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    ai_analysis_run_id uuid,
    CONSTRAINT plans_daily_date_check CHECK ((((plan_type)::text <> 'daily'::text) OR (start_date = end_date))),
    CONSTRAINT plans_date_check CHECK ((end_date >= start_date)),
    CONSTRAINT plans_source_check CHECK (((source)::text = ANY (ARRAY[('manual'::character varying)::text, ('ai'::character varying)::text, ('hybrid'::character varying)::text]))),
    CONSTRAINT plans_status_check CHECK (((status)::text = ANY (ARRAY[('draft'::character varying)::text, ('active'::character varying)::text, ('completed'::character varying)::text, ('cancelled'::character varying)::text]))),
    CONSTRAINT plans_title_check CHECK ((TRIM(BOTH FROM title) <> ''::text)),
    CONSTRAINT plans_type_check CHECK (((plan_type)::text = ANY (ARRAY[('daily'::character varying)::text, ('weekly'::character varying)::text, ('monthly'::character varying)::text, ('custom'::character varying)::text])))
);


--
-- Name: presence_checks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.presence_checks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    session_id uuid NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    requested_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    responded_at timestamp with time zone,
    response_platform character varying(20),
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT presence_expiration_check CHECK ((expires_at > requested_at)),
    CONSTRAINT presence_response_status_check CHECK (((((status)::text = ANY (ARRAY[('confirmed'::character varying)::text, ('denied'::character varying)::text])) AND (responded_at IS NOT NULL)) OR (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('expired'::character varying)::text, ('cancelled'::character varying)::text])) AND (responded_at IS NULL)))),
    CONSTRAINT presence_response_time_check CHECK (((responded_at IS NULL) OR ((responded_at >= requested_at) AND (responded_at <= expires_at)))),
    CONSTRAINT presence_status_check CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('confirmed'::character varying)::text, ('denied'::character varying)::text, ('expired'::character varying)::text, ('cancelled'::character varying)::text])))
);


--
-- Name: refresh_tokens; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.refresh_tokens (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    family_id uuid NOT NULL,
    token_hash text NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    revoked_at timestamp with time zone,
    replaced_by uuid,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT refresh_tokens_expiry_check CHECK ((expires_at > created_at))
);


--
-- Name: session_pauses; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.session_pauses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    session_id uuid NOT NULL,
    paused_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    resumed_at timestamp with time zone,
    reason character varying(100),
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT pauses_time_check CHECK (((resumed_at IS NULL) OR (resumed_at >= paused_at)))
);


--
-- Name: time_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.time_sessions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    activity_id uuid NOT NULL,
    session_type character varying(20) DEFAULT 'stopwatch'::character varying NOT NULL,
    status character varying(20) DEFAULT 'running'::character varying NOT NULL,
    started_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    ended_at timestamp with time zone,
    target_duration_seconds integer,
    source_platform character varying(20) DEFAULT 'unknown'::character varying NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    task_id uuid,
    plan_item_id uuid,
    device_id uuid,
    CONSTRAINT sessions_completion_check CHECK (((((status)::text = ANY (ARRAY[('completed'::character varying)::text, ('cancelled'::character varying)::text])) AND (ended_at IS NOT NULL)) OR (((status)::text = ANY (ARRAY[('running'::character varying)::text, ('paused'::character varying)::text])) AND (ended_at IS NULL)))),
    CONSTRAINT sessions_status_check CHECK (((status)::text = ANY (ARRAY[('running'::character varying)::text, ('paused'::character varying)::text, ('completed'::character varying)::text, ('cancelled'::character varying)::text]))),
    CONSTRAINT sessions_target_check CHECK (((target_duration_seconds IS NULL) OR (target_duration_seconds > 0))),
    CONSTRAINT sessions_time_check CHECK (((ended_at IS NULL) OR (ended_at >= started_at))),
    CONSTRAINT sessions_type_check CHECK (((session_type)::text = ANY (ARRAY[('stopwatch'::character varying)::text, ('focus'::character varying)::text, ('manual'::character varying)::text])))
);


--
-- Name: session_analytics; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.session_analytics AS
 WITH pause_totals AS (
         SELECT session_pauses.session_id,
            sum(EXTRACT(epoch FROM (session_pauses.resumed_at - session_pauses.paused_at))) AS paused_seconds
           FROM public.session_pauses
          WHERE (session_pauses.resumed_at IS NOT NULL)
          GROUP BY session_pauses.session_id
        ), presence_totals AS (
         SELECT presence_checks.session_id,
            count(*) AS total_checks,
            count(*) FILTER (WHERE ((presence_checks.status)::text = 'confirmed'::text)) AS confirmed_checks,
            count(*) FILTER (WHERE ((presence_checks.status)::text = 'expired'::text)) AS expired_checks
           FROM public.presence_checks
          GROUP BY presence_checks.session_id
        )
 SELECT s.id AS session_id,
    s.user_id,
    s.activity_id,
    s.task_id,
    s.plan_item_id,
    a.name AS activity_name,
    s.started_at,
    s.ended_at,
    EXTRACT(epoch FROM (s.ended_at - s.started_at)) AS total_seconds,
    COALESCE(p.paused_seconds, (0)::numeric) AS paused_seconds,
    (EXTRACT(epoch FROM (s.ended_at - s.started_at)) - COALESCE(p.paused_seconds, (0)::numeric)) AS active_seconds,
    COALESCE(pc.total_checks, (0)::bigint) AS total_checks,
    COALESCE(pc.confirmed_checks, (0)::bigint) AS confirmed_checks,
    COALESCE(pc.expired_checks, (0)::bigint) AS expired_checks
   FROM (((public.time_sessions s
     JOIN public.activities a ON ((s.activity_id = a.id)))
     LEFT JOIN pause_totals p ON ((s.id = p.session_id)))
     LEFT JOIN presence_totals pc ON ((s.id = pc.session_id)))
  WHERE ((s.status)::text = 'completed'::text);


--
-- Name: sync_operations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.sync_operations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    device_id uuid NOT NULL,
    operation_id uuid NOT NULL,
    entity_type character varying(50) NOT NULL,
    entity_id uuid,
    operation_type character varying(20) NOT NULL,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    client_created_at timestamp with time zone NOT NULL,
    processed_at timestamp with time zone,
    error_message text,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT sync_status_check CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('processing'::character varying)::text, ('completed'::character varying)::text, ('failed'::character varying)::text, ('conflict'::character varying)::text]))),
    CONSTRAINT sync_type_check CHECK (((operation_type)::text = ANY (ARRAY[('create'::character varying)::text, ('update'::character varying)::text, ('delete'::character varying)::text])))
);


--
-- Name: tasks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tasks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    goal_id uuid,
    activity_id uuid,
    title character varying(200) NOT NULL,
    description text,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    priority character varying(10) DEFAULT 'medium'::character varying NOT NULL,
    estimated_duration_seconds integer,
    due_at timestamp with time zone,
    completed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT tasks_completion_check CHECK (((((status)::text = 'completed'::text) AND (completed_at IS NOT NULL)) OR (((status)::text <> 'completed'::text) AND (completed_at IS NULL)))),
    CONSTRAINT tasks_duration_check CHECK (((estimated_duration_seconds IS NULL) OR (estimated_duration_seconds > 0))),
    CONSTRAINT tasks_priority_check CHECK (((priority)::text = ANY (ARRAY[('low'::character varying)::text, ('medium'::character varying)::text, ('high'::character varying)::text]))),
    CONSTRAINT tasks_status_check CHECK (((status)::text = ANY (ARRAY[('pending'::character varying)::text, ('in_progress'::character varying)::text, ('completed'::character varying)::text, ('cancelled'::character varying)::text]))),
    CONSTRAINT tasks_title_check CHECK ((TRIM(BOTH FROM title) <> ''::text))
);


--
-- Name: user_auth_providers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_auth_providers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    provider character varying(30) NOT NULL,
    provider_user_id text NOT NULL,
    provider_email character varying(255),
    linked_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    last_used_at timestamp with time zone,
    CONSTRAINT auth_provider_type_check CHECK (((provider)::text = ANY (ARRAY[('google'::character varying)::text, ('apple'::character varying)::text])))
);


--
-- Name: user_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_preferences (
    user_id uuid NOT NULL,
    language character varying(10) DEFAULT 'en'::character varying NOT NULL,
    theme character varying(10) DEFAULT 'system'::character varying NOT NULL,
    timezone character varying(100) DEFAULT 'UTC'::character varying NOT NULL,
    notifications_enabled boolean DEFAULT true NOT NULL,
    week_start_day smallint DEFAULT 6 NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT preferences_theme_check CHECK (((theme)::text = ANY (ARRAY[('light'::character varying)::text, ('dark'::character varying)::text, ('system'::character varying)::text]))),
    CONSTRAINT preferences_week_start_check CHECK (((week_start_day >= 0) AND (week_start_day <= 6)))
);


--
-- Name: user_daily_analytics; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.user_daily_analytics AS
 SELECT s.user_id,
    ((s.started_at AT TIME ZONE COALESCE(p.timezone, 'UTC'::character varying)))::date AS activity_date,
    count(*) AS total_sessions,
    count(DISTINCT s.activity_id) AS total_activities,
    sum(s.total_seconds) AS total_seconds,
    sum(s.paused_seconds) AS paused_seconds,
    sum(s.active_seconds) AS active_seconds,
    sum(s.total_checks) AS total_presence_checks,
    sum(s.confirmed_checks) AS confirmed_presence_checks
   FROM (public.session_analytics s
     LEFT JOIN public.user_preferences p ON ((s.user_id = p.user_id)))
  GROUP BY s.user_id, (((s.started_at AT TIME ZONE COALESCE(p.timezone, 'UTC'::character varying)))::date);


--
-- Name: user_planning_preferences; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_planning_preferences (
    user_id uuid NOT NULL,
    preferred_focus_minutes integer DEFAULT 25 NOT NULL,
    preferred_break_minutes integer DEFAULT 5 NOT NULL,
    daily_productive_minutes integer DEFAULT 240 NOT NULL,
    planning_buffer_minutes integer DEFAULT 30 NOT NULL,
    preferred_energy_period character varying(20) DEFAULT 'flexible'::character varying NOT NULL,
    ai_planning_enabled boolean DEFAULT true NOT NULL,
    auto_adaptation_enabled boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT preferences_break_check CHECK (((preferred_break_minutes >= 0) AND (preferred_break_minutes <= 1440))),
    CONSTRAINT preferences_buffer_check CHECK (((planning_buffer_minutes >= 0) AND (planning_buffer_minutes <= 1440))),
    CONSTRAINT preferences_energy_check CHECK (((preferred_energy_period)::text = ANY (ARRAY[('morning'::character varying)::text, ('afternoon'::character varying)::text, ('evening'::character varying)::text, ('night'::character varying)::text, ('flexible'::character varying)::text]))),
    CONSTRAINT preferences_focus_check CHECK (((preferred_focus_minutes >= 1) AND (preferred_focus_minutes <= 1440))),
    CONSTRAINT preferences_productivity_check CHECK (((daily_productive_minutes >= 0) AND (daily_productive_minutes <= 1440)))
);


--
-- Name: user_profiles; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_profiles (
    user_id uuid NOT NULL,
    first_name character varying(100),
    last_name character varying(100),
    avatar_url text,
    date_of_birth date,
    onboarding_completed boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


--
-- Name: user_routines; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.user_routines (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    activity_id uuid,
    title character varying(150) NOT NULL,
    routine_type character varying(20) NOT NULL,
    day_of_week smallint NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    crosses_midnight boolean DEFAULT false NOT NULL,
    is_fixed boolean DEFAULT true NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT routines_day_check CHECK (((day_of_week >= 0) AND (day_of_week <= 6))),
    CONSTRAINT routines_time_check CHECK ((((crosses_midnight = false) AND (end_time > start_time)) OR ((crosses_midnight = true) AND (end_time < start_time)))),
    CONSTRAINT routines_title_check CHECK ((TRIM(BOTH FROM title) <> ''::text)),
    CONSTRAINT routines_type_check CHECK (((routine_type)::text = ANY (ARRAY[('sleep'::character varying)::text, ('work'::character varying)::text, ('study'::character varying)::text, ('exercise'::character varying)::text, ('meal'::character varying)::text, ('personal'::character varying)::text, ('other'::character varying)::text])))
);


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email character varying(255) NOT NULL,
    password_hash text,
    status character varying(20) DEFAULT 'pending'::character varying NOT NULL,
    email_verified_at timestamp with time zone,
    last_login_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp with time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    deleted_at timestamp with time zone,
    CONSTRAINT users_status_check CHECK (((status)::text = ANY (ARRAY[('active'::character varying)::text, ('pending'::character varying)::text, ('suspended'::character varying)::text, ('deleted'::character varying)::text])))
);


--
-- Name: activities activities_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT activities_pkey PRIMARY KEY (id);


--
-- Name: activities activities_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT activities_user_id_unique UNIQUE (user_id, id);


--
-- Name: ai_analysis_runs ai_analysis_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_analysis_runs
    ADD CONSTRAINT ai_analysis_runs_pkey PRIMARY KEY (id);


--
-- Name: ai_insights ai_insights_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_insights
    ADD CONSTRAINT ai_insights_pkey PRIMARY KEY (id);


--
-- Name: ai_recommendations ai_recommendations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_recommendations
    ADD CONSTRAINT ai_recommendations_pkey PRIMARY KEY (id);


--
-- Name: ai_analysis_runs ai_runs_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_analysis_runs
    ADD CONSTRAINT ai_runs_user_id_unique UNIQUE (user_id, id);


--
-- Name: user_auth_providers auth_provider_identity_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_auth_providers
    ADD CONSTRAINT auth_provider_identity_unique UNIQUE (provider, provider_user_id);


--
-- Name: user_auth_providers auth_user_provider_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_auth_providers
    ADD CONSTRAINT auth_user_provider_unique UNIQUE (user_id, provider);


--
-- Name: categories categories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_pkey PRIMARY KEY (id);


--
-- Name: categories categories_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_user_id_unique UNIQUE (user_id, id);


--
-- Name: notification_deliveries deliveries_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_deliveries
    ADD CONSTRAINT deliveries_unique UNIQUE (notification_id, device_id, channel);


--
-- Name: devices devices_identifier_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT devices_identifier_unique UNIQUE (user_id, device_identifier);


--
-- Name: devices devices_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT devices_pkey PRIMARY KEY (id);


--
-- Name: devices devices_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT devices_user_id_unique UNIQUE (user_id, id);


--
-- Name: goals goals_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.goals
    ADD CONSTRAINT goals_pkey PRIMARY KEY (id);


--
-- Name: goals goals_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.goals
    ADD CONSTRAINT goals_user_id_unique UNIQUE (user_id, id);


--
-- Name: ai_insights insights_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_insights
    ADD CONSTRAINT insights_user_id_unique UNIQUE (user_id, id);


--
-- Name: notification_deliveries notification_deliveries_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_deliveries
    ADD CONSTRAINT notification_deliveries_pkey PRIMARY KEY (id);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);


--
-- Name: notifications notifications_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_user_id_unique UNIQUE (user_id, id);


--
-- Name: session_pauses pauses_no_overlap; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.session_pauses
    ADD CONSTRAINT pauses_no_overlap EXCLUDE USING gist (session_id WITH =, tstzrange(paused_at, resumed_at, '[)'::text) WITH &&);


--
-- Name: plan_items plan_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_items
    ADD CONSTRAINT plan_items_pkey PRIMARY KEY (id);


--
-- Name: plan_items plan_items_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_items
    ADD CONSTRAINT plan_items_user_id_unique UNIQUE (user_id, id);


--
-- Name: plan_revisions plan_revisions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_revisions
    ADD CONSTRAINT plan_revisions_pkey PRIMARY KEY (id);


--
-- Name: plans plans_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plans
    ADD CONSTRAINT plans_pkey PRIMARY KEY (id);


--
-- Name: plans plans_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plans
    ADD CONSTRAINT plans_user_id_unique UNIQUE (user_id, id);


--
-- Name: presence_checks presence_checks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.presence_checks
    ADD CONSTRAINT presence_checks_pkey PRIMARY KEY (id);


--
-- Name: refresh_tokens refresh_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT refresh_tokens_pkey PRIMARY KEY (id);


--
-- Name: refresh_tokens refresh_tokens_token_hash_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT refresh_tokens_token_hash_key UNIQUE (token_hash);


--
-- Name: plan_revisions revisions_version_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_revisions
    ADD CONSTRAINT revisions_version_unique UNIQUE (plan_id, version_number);


--
-- Name: session_pauses session_pauses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.session_pauses
    ADD CONSTRAINT session_pauses_pkey PRIMARY KEY (id);


--
-- Name: time_sessions sessions_no_overlap; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.time_sessions
    ADD CONSTRAINT sessions_no_overlap EXCLUDE USING gist (user_id WITH =, tstzrange(started_at, ended_at, '[)'::text) WITH &&) WHERE (((status)::text = ANY (ARRAY[('running'::character varying)::text, ('paused'::character varying)::text, ('completed'::character varying)::text])));


--
-- Name: sync_operations sync_operation_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_operations
    ADD CONSTRAINT sync_operation_unique UNIQUE (user_id, operation_id);


--
-- Name: sync_operations sync_operations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_operations
    ADD CONSTRAINT sync_operations_pkey PRIMARY KEY (id);


--
-- Name: tasks tasks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tasks
    ADD CONSTRAINT tasks_pkey PRIMARY KEY (id);


--
-- Name: tasks tasks_user_id_unique; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tasks
    ADD CONSTRAINT tasks_user_id_unique UNIQUE (user_id, id);


--
-- Name: time_sessions time_sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.time_sessions
    ADD CONSTRAINT time_sessions_pkey PRIMARY KEY (id);


--
-- Name: user_auth_providers user_auth_providers_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_auth_providers
    ADD CONSTRAINT user_auth_providers_pkey PRIMARY KEY (id);


--
-- Name: user_planning_preferences user_planning_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_planning_preferences
    ADD CONSTRAINT user_planning_preferences_pkey PRIMARY KEY (user_id);


--
-- Name: user_preferences user_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_preferences
    ADD CONSTRAINT user_preferences_pkey PRIMARY KEY (user_id);


--
-- Name: user_profiles user_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_pkey PRIMARY KEY (user_id);


--
-- Name: user_routines user_routines_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_routines
    ADD CONSTRAINT user_routines_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: activities_category_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX activities_category_idx ON public.activities USING btree (user_id, category_id);


--
-- Name: activities_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX activities_user_idx ON public.activities USING btree (user_id);


--
-- Name: ai_runs_user_date_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX ai_runs_user_date_idx ON public.ai_analysis_runs USING btree (user_id, created_at DESC);


--
-- Name: auth_providers_user_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX auth_providers_user_idx ON public.user_auth_providers USING btree (user_id);


--
-- Name: categories_user_name_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX categories_user_name_unique ON public.categories USING btree (user_id, lower(TRIM(BOTH FROM name)));


--
-- Name: deliveries_device_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX deliveries_device_idx ON public.notification_deliveries USING btree (user_id, device_id);


--
-- Name: deliveries_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX deliveries_status_idx ON public.notification_deliveries USING btree (status, created_at);


--
-- Name: devices_user_active_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX devices_user_active_idx ON public.devices USING btree (user_id, is_active);


--
-- Name: goals_user_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX goals_user_status_idx ON public.goals USING btree (user_id, status);


--
-- Name: idx_refresh_tokens_family_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_refresh_tokens_family_id ON public.refresh_tokens USING btree (family_id);


--
-- Name: idx_refresh_tokens_user_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_refresh_tokens_user_id ON public.refresh_tokens USING btree (user_id);


--
-- Name: insights_analysis_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX insights_analysis_idx ON public.ai_insights USING btree (user_id, analysis_run_id);


--
-- Name: insights_user_date_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX insights_user_date_idx ON public.ai_insights USING btree (user_id, created_at DESC);


--
-- Name: notifications_scheduled_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX notifications_scheduled_idx ON public.notifications USING btree (scheduled_at);


--
-- Name: notifications_unread_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX notifications_unread_idx ON public.notifications USING btree (user_id, created_at DESC) WHERE (read_at IS NULL);


--
-- Name: notifications_user_date_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX notifications_user_date_idx ON public.notifications USING btree (user_id, created_at DESC);


--
-- Name: pauses_one_open_per_session; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX pauses_one_open_per_session ON public.session_pauses USING btree (session_id) WHERE (resumed_at IS NULL);


--
-- Name: pauses_session_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX pauses_session_idx ON public.session_pauses USING btree (session_id);


--
-- Name: plan_items_activity_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX plan_items_activity_idx ON public.plan_items USING btree (user_id, activity_id);


--
-- Name: plan_items_calendar_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX plan_items_calendar_idx ON public.plan_items USING btree (user_id, scheduled_start);


--
-- Name: plan_items_plan_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX plan_items_plan_idx ON public.plan_items USING btree (plan_id);


--
-- Name: plan_items_task_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX plan_items_task_idx ON public.plan_items USING btree (user_id, task_id);


--
-- Name: plans_ai_run_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX plans_ai_run_idx ON public.plans USING btree (user_id, ai_analysis_run_id);


--
-- Name: plans_user_date_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX plans_user_date_idx ON public.plans USING btree (user_id, start_date, end_date);


--
-- Name: plans_user_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX plans_user_status_idx ON public.plans USING btree (user_id, status);


--
-- Name: presence_one_pending_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX presence_one_pending_idx ON public.presence_checks USING btree (session_id) WHERE ((status)::text = 'pending'::text);


--
-- Name: presence_session_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX presence_session_idx ON public.presence_checks USING btree (session_id, requested_at);


--
-- Name: recommendations_insight_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX recommendations_insight_idx ON public.ai_recommendations USING btree (user_id, insight_id);


--
-- Name: recommendations_user_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX recommendations_user_status_idx ON public.ai_recommendations USING btree (user_id, status);


--
-- Name: revisions_user_date_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX revisions_user_date_idx ON public.plan_revisions USING btree (user_id, created_at DESC);


--
-- Name: routines_user_day_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX routines_user_day_idx ON public.user_routines USING btree (user_id, day_of_week) WHERE (is_active = true);


--
-- Name: sessions_activity_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX sessions_activity_idx ON public.time_sessions USING btree (user_id, activity_id);


--
-- Name: sessions_device_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX sessions_device_idx ON public.time_sessions USING btree (user_id, device_id);


--
-- Name: sessions_one_active_per_user; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX sessions_one_active_per_user ON public.time_sessions USING btree (user_id) WHERE ((status)::text = ANY (ARRAY[('running'::character varying)::text, ('paused'::character varying)::text]));


--
-- Name: sessions_plan_item_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX sessions_plan_item_idx ON public.time_sessions USING btree (user_id, plan_item_id);


--
-- Name: sessions_task_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX sessions_task_idx ON public.time_sessions USING btree (user_id, task_id);


--
-- Name: sessions_user_date_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX sessions_user_date_idx ON public.time_sessions USING btree (user_id, started_at DESC);


--
-- Name: sync_operations_device_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX sync_operations_device_idx ON public.sync_operations USING btree (user_id, device_id, created_at);


--
-- Name: sync_operations_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX sync_operations_status_idx ON public.sync_operations USING btree (user_id, status);


--
-- Name: tasks_activity_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tasks_activity_idx ON public.tasks USING btree (user_id, activity_id);


--
-- Name: tasks_goal_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tasks_goal_idx ON public.tasks USING btree (user_id, goal_id);


--
-- Name: tasks_user_due_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tasks_user_due_idx ON public.tasks USING btree (user_id, due_at);


--
-- Name: tasks_user_status_idx; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX tasks_user_status_idx ON public.tasks USING btree (user_id, status);


--
-- Name: users_email_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX users_email_unique ON public.users USING btree (lower((email)::text));


--
-- Name: activities activities_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER activities_updated_at BEFORE UPDATE ON public.activities FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: categories categories_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER categories_updated_at BEFORE UPDATE ON public.categories FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: time_sessions close_pending_presence_checks_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER close_pending_presence_checks_trigger AFTER UPDATE OF ended_at ON public.time_sessions FOR EACH ROW WHEN (((new.ended_at IS NOT NULL) AND (old.ended_at IS DISTINCT FROM new.ended_at))) EXECUTE FUNCTION public.close_pending_presence_checks();


--
-- Name: notification_deliveries deliveries_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER deliveries_updated_at BEFORE UPDATE ON public.notification_deliveries FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: devices devices_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER devices_updated_at BEFORE UPDATE ON public.devices FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: goals goals_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER goals_updated_at BEFORE UPDATE ON public.goals FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: plan_items plan_items_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER plan_items_updated_at BEFORE UPDATE ON public.plan_items FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: user_planning_preferences planning_preferences_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER planning_preferences_updated_at BEFORE UPDATE ON public.user_planning_preferences FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: plans plans_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER plans_updated_at BEFORE UPDATE ON public.plans FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: user_preferences preferences_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER preferences_updated_at BEFORE UPDATE ON public.user_preferences FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: user_profiles profiles_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER profiles_updated_at BEFORE UPDATE ON public.user_profiles FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: ai_recommendations recommendations_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER recommendations_updated_at BEFORE UPDATE ON public.ai_recommendations FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: user_routines routines_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER routines_updated_at BEFORE UPDATE ON public.user_routines FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: time_sessions sessions_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER sessions_updated_at BEFORE UPDATE ON public.time_sessions FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: tasks tasks_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER tasks_updated_at BEFORE UPDATE ON public.tasks FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: users users_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER users_updated_at BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


--
-- Name: plans validate_plan_boundaries_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER validate_plan_boundaries_trigger BEFORE UPDATE OF start_date, end_date, timezone ON public.plans FOR EACH ROW WHEN (((old.start_date IS DISTINCT FROM new.start_date) OR (old.end_date IS DISTINCT FROM new.end_date) OR ((old.timezone)::text IS DISTINCT FROM (new.timezone)::text))) EXECUTE FUNCTION public.validate_plan_boundaries();


--
-- Name: plan_items validate_plan_item_dates_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER validate_plan_item_dates_trigger BEFORE INSERT OR UPDATE ON public.plan_items FOR EACH ROW EXECUTE FUNCTION public.validate_plan_item_dates();


--
-- Name: presence_checks validate_presence_time_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER validate_presence_time_trigger BEFORE INSERT OR UPDATE ON public.presence_checks FOR EACH ROW EXECUTE FUNCTION public.validate_presence_time();


--
-- Name: session_pauses validate_session_pause; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER validate_session_pause BEFORE INSERT OR UPDATE ON public.session_pauses FOR EACH ROW EXECUTE FUNCTION public.validate_pause_boundaries();


--
-- Name: time_sessions validate_session_task_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER validate_session_task_trigger BEFORE INSERT OR UPDATE OF task_id, activity_id, user_id ON public.time_sessions FOR EACH ROW EXECUTE FUNCTION public.validate_session_task();


--
-- Name: time_sessions validate_session_update; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER validate_session_update BEFORE UPDATE OF started_at, ended_at ON public.time_sessions FOR EACH ROW EXECUTE FUNCTION public.validate_session_boundaries();


--
-- Name: tasks validate_task_activity_trigger; Type: TRIGGER; Schema: public; Owner: -
--

CREATE TRIGGER validate_task_activity_trigger BEFORE UPDATE OF activity_id ON public.tasks FOR EACH ROW WHEN ((old.activity_id IS DISTINCT FROM new.activity_id)) EXECUTE FUNCTION public.validate_task_activity();


--
-- Name: activities activities_category_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT activities_category_fk FOREIGN KEY (user_id, category_id) REFERENCES public.categories(user_id, id) ON DELETE SET NULL (category_id);


--
-- Name: activities activities_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT activities_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: ai_analysis_runs ai_runs_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_analysis_runs
    ADD CONSTRAINT ai_runs_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_auth_providers auth_providers_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_auth_providers
    ADD CONSTRAINT auth_providers_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: categories categories_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.categories
    ADD CONSTRAINT categories_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: notification_deliveries deliveries_device_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_deliveries
    ADD CONSTRAINT deliveries_device_fk FOREIGN KEY (user_id, device_id) REFERENCES public.devices(user_id, id) ON DELETE CASCADE;


--
-- Name: notification_deliveries deliveries_notification_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_deliveries
    ADD CONSTRAINT deliveries_notification_fk FOREIGN KEY (user_id, notification_id) REFERENCES public.notifications(user_id, id) ON DELETE CASCADE;


--
-- Name: devices devices_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT devices_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: goals goals_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.goals
    ADD CONSTRAINT goals_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: ai_insights insights_analysis_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_insights
    ADD CONSTRAINT insights_analysis_fk FOREIGN KEY (user_id, analysis_run_id) REFERENCES public.ai_analysis_runs(user_id, id) ON DELETE CASCADE;


--
-- Name: notifications notifications_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: session_pauses pauses_session_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.session_pauses
    ADD CONSTRAINT pauses_session_fk FOREIGN KEY (session_id) REFERENCES public.time_sessions(id) ON DELETE CASCADE;


--
-- Name: plan_items plan_items_activity_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_items
    ADD CONSTRAINT plan_items_activity_fk FOREIGN KEY (user_id, activity_id) REFERENCES public.activities(user_id, id) ON DELETE SET NULL (activity_id);


--
-- Name: plan_items plan_items_plan_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_items
    ADD CONSTRAINT plan_items_plan_fk FOREIGN KEY (user_id, plan_id) REFERENCES public.plans(user_id, id) ON DELETE CASCADE;


--
-- Name: plan_items plan_items_task_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_items
    ADD CONSTRAINT plan_items_task_fk FOREIGN KEY (user_id, task_id) REFERENCES public.tasks(user_id, id) ON DELETE SET NULL (task_id);


--
-- Name: user_planning_preferences planning_preferences_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_planning_preferences
    ADD CONSTRAINT planning_preferences_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: plans plans_ai_run_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plans
    ADD CONSTRAINT plans_ai_run_fk FOREIGN KEY (user_id, ai_analysis_run_id) REFERENCES public.ai_analysis_runs(user_id, id) ON DELETE SET NULL (ai_analysis_run_id);


--
-- Name: plans plans_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plans
    ADD CONSTRAINT plans_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: presence_checks presence_session_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.presence_checks
    ADD CONSTRAINT presence_session_fk FOREIGN KEY (session_id) REFERENCES public.time_sessions(id) ON DELETE CASCADE;


--
-- Name: ai_recommendations recommendations_insight_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.ai_recommendations
    ADD CONSTRAINT recommendations_insight_fk FOREIGN KEY (user_id, insight_id) REFERENCES public.ai_insights(user_id, id) ON DELETE CASCADE;


--
-- Name: refresh_tokens refresh_tokens_replaced_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT refresh_tokens_replaced_by_fkey FOREIGN KEY (replaced_by) REFERENCES public.refresh_tokens(id);


--
-- Name: refresh_tokens refresh_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT refresh_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: plan_revisions revisions_ai_run_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_revisions
    ADD CONSTRAINT revisions_ai_run_fk FOREIGN KEY (user_id, ai_analysis_run_id) REFERENCES public.ai_analysis_runs(user_id, id) ON DELETE SET NULL (ai_analysis_run_id);


--
-- Name: plan_revisions revisions_plan_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.plan_revisions
    ADD CONSTRAINT revisions_plan_fk FOREIGN KEY (user_id, plan_id) REFERENCES public.plans(user_id, id) ON DELETE CASCADE;


--
-- Name: user_routines routines_activity_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_routines
    ADD CONSTRAINT routines_activity_fk FOREIGN KEY (user_id, activity_id) REFERENCES public.activities(user_id, id) ON DELETE SET NULL (activity_id);


--
-- Name: user_routines routines_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_routines
    ADD CONSTRAINT routines_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: time_sessions sessions_activity_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.time_sessions
    ADD CONSTRAINT sessions_activity_fk FOREIGN KEY (user_id, activity_id) REFERENCES public.activities(user_id, id);


--
-- Name: time_sessions sessions_device_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.time_sessions
    ADD CONSTRAINT sessions_device_fk FOREIGN KEY (user_id, device_id) REFERENCES public.devices(user_id, id) ON DELETE SET NULL (device_id);


--
-- Name: time_sessions sessions_plan_item_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.time_sessions
    ADD CONSTRAINT sessions_plan_item_fk FOREIGN KEY (user_id, plan_item_id) REFERENCES public.plan_items(user_id, id) ON DELETE SET NULL (plan_item_id);


--
-- Name: time_sessions sessions_task_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.time_sessions
    ADD CONSTRAINT sessions_task_fk FOREIGN KEY (user_id, task_id) REFERENCES public.tasks(user_id, id) ON DELETE SET NULL (task_id);


--
-- Name: time_sessions sessions_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.time_sessions
    ADD CONSTRAINT sessions_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: sync_operations sync_device_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sync_operations
    ADD CONSTRAINT sync_device_fk FOREIGN KEY (user_id, device_id) REFERENCES public.devices(user_id, id) ON DELETE CASCADE;


--
-- Name: tasks tasks_activity_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tasks
    ADD CONSTRAINT tasks_activity_fk FOREIGN KEY (user_id, activity_id) REFERENCES public.activities(user_id, id) ON DELETE SET NULL (activity_id);


--
-- Name: tasks tasks_goal_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tasks
    ADD CONSTRAINT tasks_goal_fk FOREIGN KEY (user_id, goal_id) REFERENCES public.goals(user_id, id) ON DELETE SET NULL (goal_id);


--
-- Name: tasks tasks_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tasks
    ADD CONSTRAINT tasks_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_preferences user_preferences_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_preferences
    ADD CONSTRAINT user_preferences_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: user_profiles user_profiles_user_fk; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_user_fk FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict INLIKSZVqvcgmoIHtgfSx2aJ0qhv6Y5nUCMLuC0riRI3cCbDMPuWEvH59Upkguk

