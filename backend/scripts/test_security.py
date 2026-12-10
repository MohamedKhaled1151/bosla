import secrets
from uuid import uuid4

import requests


BASE_URL = "http://127.0.0.1:8000/api/v1"

passed = 0


def api(method, path, data=None, headers=None, expected=200):

    global passed

    response = requests.request(
        method,
        f"{BASE_URL}{path}",
        json=data,
        headers=headers,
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


def create_user():

    credentials = {
        "email": f"security.{uuid4().hex}@example.com",
        "password": secrets.token_urlsafe(24),
    }

    api(
        "POST",
        "/auth/register",
        credentials,
        expected=201,
    )

    tokens = api(
        "POST",
        "/auth/login",
        credentials,
    )

    return {
        "Authorization": (
            f"Bearer {tokens['access_token']}"
        )
    }


def main():

    print("=" * 60)
    print("BOSLA USER ISOLATION SECURITY TEST")
    print("=" * 60)

    user_a = create_user()
    user_b = create_user()

    category = api(
        "POST",
        "/categories",
        {"name": "Private Category"},
        headers=user_a,
        expected=201,
    )

    activity = api(
        "POST",
        "/activities",
        {
            "name": "Private Activity",
            "category_id": category["id"],
        },
        headers=user_a,
        expected=201,
    )

    goal = api(
        "POST",
        "/goals",
        {"title": "Private Goal"},
        headers=user_a,
        expected=201,
    )

    task = api(
        "POST",
        "/tasks",
        {
            "title": "Private Task",
            "goal_id": goal["id"],
            "activity_id": activity["id"],
        },
        headers=user_a,
        expected=201,
    )

    resources = [
        ("categories", category, {"name": "Modified"}),
        ("activities", activity, {"name": "Modified"}),
        ("goals", goal, {"title": "Modified"}),
        ("tasks", task, {"title": "Modified"}),
    ]

    for path, resource, changes in resources:

        endpoint = f"/{path}/{resource['id']}"

        api(
            "GET",
            endpoint,
            headers=user_b,
            expected=404,
        )

        api(
            "PATCH",
            endpoint,
            changes,
            headers=user_b,
            expected=404,
        )

        api(
            "DELETE",
            endpoint,
            headers=user_b,
            expected=404,
        )

        records = api(
            "GET",
            f"/{path}",
            headers=user_b,
        )

        check(
            len(records) == 0,
            f"Private {path} are not exposed",
        )

        original = api(
            "GET",
            endpoint,
            headers=user_a,
        )

        check(
            original == resource,
            f"Owner's {path} remain unchanged",
        )

    api(
        "POST",
        "/activities",
        {
            "name": "Invalid Activity",
            "category_id": category["id"],
        },
        headers=user_b,
        expected=409,
    )

    api(
        "POST",
        "/tasks",
        {
            "title": "Invalid Task",
            "goal_id": goal["id"],
        },
        headers=user_b,
        expected=409,
    )

    api(
        "POST",
        "/focus/start",
        {
            "activity_id": activity["id"],
        },
        headers=user_b,
        expected=404,
    )

    for path in [
        "/users/profile",
        "/categories",
        "/tasks",
        "/focus/sessions",
        "/dashboard/home",
        "/ai/recommendations",
        "/devices",
        "/sync/operations",
    ]:

        api(
            "GET",
            path,
            expected=401,
        )

    print("=" * 60)
    print("SECURITY TEST COMPLETED")
    print(f"Passed checks: {passed}")
    print("=" * 60)


if __name__ == "__main__":
    main()