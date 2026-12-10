import json

from urllib.request import Request, urlopen
from urllib.error import HTTPError


BASE_URL = "http://127.0.0.1:8000/api/v1/auth"

TEST_EMAIL = "bosla.test@example.com"
TEST_PASSWORD = "BoslaTestPassword2026!"


def post_request(endpoint, data):

    request = Request(
        f"{BASE_URL}/{endpoint}",
        data=json.dumps(data).encode("utf-8"),
        headers={
            "Content-Type": "application/json"
        },
        method="POST"
    )

    try:

        with urlopen(request, timeout=30) as response:

            return response.status

    except HTTPError as error:

        return error.code


def main():

    tests = [
        (
            "Duplicate Email",
            "register",
            {
                "email": TEST_EMAIL,
                "password": TEST_PASSWORD
            },
            409
        ),
        (
            "Case-insensitive Duplicate Email",
            "register",
            {
                "email": TEST_EMAIL.upper(),
                "password": TEST_PASSWORD
            },
            409
        ),
        (
            "Invalid Email",
            "register",
            {
                "email": "invalid-email",
                "password": TEST_PASSWORD
            },
            422
        ),
        (
            "Short Password",
            "register",
            {
                "email": "short.test@example.com",
                "password": "123"
            },
            422
        ),
        (
            "Missing Password",
            "register",
            {
                "email": "missing.test@example.com"
            },
            422
        ),
        (
            "Incorrect Password",
            "login",
            {
                "email": TEST_EMAIL,
                "password": "WrongPassword123!"
            },
            401
        ),
        (
            "Nonexistent User",
            "login",
            {
                "email": "unknown.test@example.com",
                "password": TEST_PASSWORD
            },
            401
        )
    ]

    passed = 0

    for name, endpoint, data, expected in tests:

        actual = post_request(endpoint, data)

        if actual == expected:

            passed += 1

            print(f"{name}: PASS ({actual})")

        else:

            print(
                f"{name}: FAILED "
                f"(Expected {expected}, Received {actual})"
            )

    print("-" * 40)

    print(f"Total Tests: {len(tests)}")
    print(f"Passed: {passed}")
    print(f"Failed: {len(tests) - passed}")

    if passed != len(tests):
        raise SystemExit(1)


if __name__ == "__main__":
    main()