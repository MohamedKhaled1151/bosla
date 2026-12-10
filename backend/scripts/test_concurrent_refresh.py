import json
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier
from urllib.request import Request, urlopen
from urllib.error import HTTPError


BASE_URL = "http://127.0.0.1:8000/api/v1/auth"

barrier = Barrier(2)


def post_request(endpoint, data):

    request = Request(
        f"{BASE_URL}/{endpoint}",
        data=json.dumps(data).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST"
    )

    try:

        with urlopen(request, timeout=30) as response:

            return response.status, json.loads(
                response.read().decode("utf-8")
            )

    except HTTPError as error:

        return error.code, None


def refresh_request(token):

    barrier.wait(timeout=10)

    status, _ = post_request(
        "refresh",
        {"refresh_token": token}
    )

    return status


def main():

    status, response = post_request(
        "login",
        {
            "email": "bosla.test@example.com",
            "password": "BoslaTestPassword2026!"
        }
    )

    if status != 200:
        print("Login: FAILED")
        return

    print("Login: PASS")

    token = response["refresh_token"]

    with ThreadPoolExecutor(max_workers=2) as executor:

        first = executor.submit(
            refresh_request,
            token
        )

        second = executor.submit(
            refresh_request,
            token
        )

        results = [
            first.result(),
            second.result()
        ]

    print("Request A:", results[0])
    print("Request B:", results[1])

    if sorted(results) == [200, 401]:

        print("Concurrent Refresh Test: PASS")

    else:

        print("Concurrent Refresh Test: FAILED")


if __name__ == "__main__":
    main()