import secrets
import time

from datetime import datetime, timedelta
from uuid import uuid4
from zoneinfo import ZoneInfo

import requests


BASE_URL = "http://127.0.0.1:8000/api/v1"

EMAIL = f"demo.{uuid4().hex[:8]}@example.com"
PASSWORD = secrets.token_urlsafe(24)

HEADERS = {}

passed = 0


def api(method, path, data=None, expected=200, headers=None):

    global passed

    response = requests.request(
        method=method,
        url=f"{BASE_URL}{path}",
        json=data,
        headers=HEADERS if headers is None else headers,
        timeout=30,
    )

    if response.status_code != expected:

        print(f"[FAIL] {method} {path}")
        print(f"Expected: {expected}")
        print(f"Actual: {response.status_code}")
        print(response.text)

        raise SystemExit(1)

    passed += 1

    print(f"[PASS] {method} {path}")

    if response.content:
        return response.json()

    return None


def check(condition, message):

    global passed

    if not condition:

        print(f"[FAIL] {message}")
        raise SystemExit(1)

    passed += 1

    print(f"[PASS] {message}")


def main():

    print("=" * 60)
    print("BOSLA MVP INTEGRATION TEST")
    print("=" * 60)

    print(f"Demo Email: {EMAIL}")
    print(f"Demo Password: {PASSWORD}")

    now = datetime.now(ZoneInfo("Africa/Cairo"))

    today = now.date()

    tomorrow = today + timedelta(days=1)

    # 01. Authentication

    api(
        "POST",
        "/auth/register",
        {
            "email": EMAIL,
            "password": PASSWORD,
        },
        expected=201,
    )

    tokens = api(
        "POST",
        "/auth/login",
        {
            "email": EMAIL,
            "password": PASSWORD,
        },
    )

    HEADERS["Authorization"] = (
        f"Bearer {tokens['access_token']}"
    )

    user = api("GET", "/auth/me")

    check(
        user["email"] == EMAIL,
        "Authenticated user identity",
    )

    # 02. Initial Setup

    api(
        "POST",
        "/users/setup",
        {
            "profile": {
                "first_name": "Mohamed",
                "last_name": "Demo",
            },
            "preferences": {
                "language": "en",
                "theme": "dark",
                "timezone": "Africa/Cairo",
            },
            "planning_preferences": {
                "preferred_focus_minutes": 25,
                "preferred_break_minutes": 5,
                "daily_productive_minutes": 240,
                "planning_buffer_minutes": 30,
                "preferred_energy_period": "morning",
                "ai_planning_enabled": True,
            },
        },
    )

    profile = api("GET", "/users/profile")

    check(
        profile["onboarding_completed"] is True,
        "Onboarding saved",
    )

    api("GET", "/users/preferences")

    api("GET", "/users/planning-preferences")

    # 03. Categories

    categories = {}

    for name, color in [
        ("Study", "#2563EB"),
        ("Work", "#9333EA"),
        ("Health", "#16A34A"),
        ("Personal", "#F59E0B"),
    ]:

        categories[name] = api(
            "POST",
            "/categories",
            {
                "name": name,
                "color": color,
            },
            expected=201,
        )

    api("GET", "/categories")

    # 04. Activities

    activities = {}

    for name, category in [
        ("Flutter Development", "Study"),
        ("English Practice", "Study"),
        ("Project Management", "Work"),
        ("Gym", "Health"),
    ]:

        activities[name] = api(
            "POST",
            "/activities",
            {
                "name": name,
                "category_id": categories[
                    category
                ]["id"],
            },
            expected=201,
        )

    api("GET", "/activities")

    # 05. Goals

    goal = api(
        "POST",
        "/goals",
        {
            "title": "Complete Bosla MVP",
            "priority": "high",
            "target_date": str(
                today + timedelta(days=7)
            ),
        },
        expected=201,
    )

    api("GET", "/goals")

    # 06. Tasks

    tasks = []

    for title, duration in [
        ("Build Authentication UI", 1800),
        ("Connect Backend APIs", 3600),
        ("Build Home Dashboard", 2700),
        ("Implement Focus Timer", 1800),
    ]:

        task = api(
            "POST",
            "/tasks",
            {
                "title": title,
                "goal_id": goal["id"],
                "activity_id": activities[
                    "Flutter Development"
                ]["id"],
                "priority": "high",
                "estimated_duration_seconds": duration,
            },
            expected=201,
        )

        tasks.append(task)

    api("GET", "/tasks")

    api(
        "PATCH",
        f"/tasks/{tasks[0]['id']}",
        {"status": "in_progress"},
    )

    # 07. Device Registration

    device = api(
        "POST",
        "/devices/register",
        {
            "device_identifier": str(uuid4()),
            "device_name": "Bosla Demo Device",
            "platform": "android",
        },
    )

    api("GET", "/devices")

    api(
        "POST",
        f"/devices/{device['id']}/heartbeat",
    )

    # 08. Focus Session

    session = api(
        "POST",
        "/focus/start",
        {
            "activity_id": activities[
                "Flutter Development"
            ]["id"],
            "task_id": tasks[0]["id"],
            "device_id": device["id"],
            "session_type": "focus",
            "target_duration_seconds": 1500,
            "source_platform": "android",
        },
        expected=201,
    )

    session_id = session["id"]

    active = api("GET", "/focus/active")

    check(
        active["id"] == session_id,
        "Active session retrieved",
    )

    time.sleep(1)

    api(
        "POST",
        f"/focus/sessions/{session_id}/pause",
        {"reason": "Short break"},
    )

    time.sleep(1)

    api(
        "POST",
        f"/focus/sessions/{session_id}/resume",
    )

    # 09. Smart Presence

    presence = api(
        "POST",
        f"/focus/sessions/{session_id}/presence",
        {"timeout_seconds": 60},
        expected=201,
    )

    presence_id = presence["id"]

    confirmed = api(
        "POST",
        f"/focus/sessions/{session_id}"
        f"/presence/{presence_id}/respond",
        {
            "status": "confirmed",
            "response_platform": "android",
        },
    )

    check(
        confirmed["status"] == "confirmed",
        "Presence confirmation saved",
    )

    time.sleep(1)

    ended = api(
        "POST",
        f"/focus/sessions/{session_id}/end",
        {"status": "completed"},
    )

    check(
        ended["status"] == "completed",
        "Focus session completed",
    )

    api(
        "GET",
        f"/focus/sessions/{session_id}/pauses",
    )

    api(
        "GET",
        f"/focus/sessions/{session_id}/presence",
    )

    # 10. Planner

    plan = api(
        "POST",
        "/planner/plans",
        {
            "title": "Tomorrow's Plan",
            "plan_type": "daily",
            "start_date": str(tomorrow),
            "end_date": str(tomorrow),
            "timezone": "Africa/Cairo",
        },
        expected=201,
    )

    api(
        "POST",
        "/planner/items",
        {
            "plan_id": plan["id"],
            "activity_id": activities[
                "Flutter Development"
            ]["id"],
            "title": "Morning Flutter Session",
            "item_type": "activity",
            "scheduled_start": (
                f"{tomorrow}T08:00:00+02:00"
            ),
            "scheduled_end": (
                f"{tomorrow}T10:00:00+02:00"
            ),
        },
        expected=201,
    )

    api(
        "GET",
        f"/planner/plans/{plan['id']}/timeline",
    )

    # 11. User Routines

    api(
        "POST",
        "/planner/routines",
        {
            "title": "Daily Study",
            "routine_type": "study",
            "day_of_week": tomorrow.weekday(),
            "start_time": "07:00:00",
            "end_time": "08:00:00",
            "is_fixed": True,
        },
        expected=201,
    )

    api("GET", "/planner/routines")

    # 12. AI Planning

    generated = api(
        "POST",
        "/ai/plans/generate",
        {
            "start_date": str(tomorrow),
            "plan_type": "weekly",
        },
        expected=201,
    )

    check(
        len(generated["items"]) > 0,
        "Planning engine generated tasks",
    )

    api("GET", "/ai/insights")

    api("GET", "/ai/recommendations")

    api("GET", "/ai/analysis/history")

    # 13. Dashboard and Analytics

    dashboard = api(
        "GET",
        "/dashboard/home",
    )

    analytics = api(
        "GET",
        "/analytics/today",
    )

    check(
        analytics["total_sessions"] >= 1,
        "Completed session included in analytics",
    )

    check(
        analytics["confirmed_presence_checks"] >= 1,
        "Presence included in analytics",
    )

    check(
        dashboard["active_session"] is None,
        "No running session after completion",
    )

    api("GET", "/analytics/weekly")

    # 14. Notifications

    api("GET", "/notifications")

    api("GET", "/notifications/unread-count")

    # 15. Synchronization Queue

    operation = {
        "device_id": device["id"],
        "operation_id": str(uuid4()),
        "entity_type": "task",
        "entity_id": tasks[0]["id"],
        "operation_type": "update",
        "client_created_at": now.isoformat(),
    }

    sync = api(
        "POST",
        "/sync/operations",
        operation,
    )

    repeated_sync = api(
        "POST",
        "/sync/operations",
        operation,
    )

    check(
        sync["id"] == repeated_sync["id"],
        "Duplicate sync operation prevented",
    )

    api("GET", "/sync/operations")

    # 16. Authentication Security

    api(
        "GET",
        "/users/profile",
        expected=401,
        headers={},
    )

    refreshed = api(
        "POST",
        "/auth/refresh",
        {
            "refresh_token": tokens["refresh_token"],
        },
    )

    api(
        "POST",
        "/auth/logout",
        {
            "refresh_token": refreshed[
                "refresh_token"
            ],
        },
    )

    api(
        "POST",
        "/auth/refresh",
        {
            "refresh_token": refreshed[
                "refresh_token"
            ],
        },
        expected=401,
    )

    print("=" * 60)
    print("BOSLA MVP INTEGRATION TEST COMPLETED")
    print(f"Passed checks: {passed}")
    print("=" * 60)

    print("DEMO ACCOUNT")
    print(f"Email: {EMAIL}")
    print(f"Password: {PASSWORD}")
    print("=" * 60)


if __name__ == "__main__":
    main()