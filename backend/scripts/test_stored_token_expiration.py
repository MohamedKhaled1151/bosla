import json

from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4
from urllib.request import Request, urlopen
from urllib.error import HTTPError

from app.core.security import (
    create_refresh_token,
    decode_token,
    hash_token
)

from app.db.session import SessionLocal

from app.repositories.refresh_token_repository import (
    RefreshTokenRepository
)


USER_ID = UUID(
    "727855fc-9297-4dd2-933a-098e8e17a335"
)

BASE_URL = "http://127.0.0.1:8000/api/v1/auth"


def main():

    token = create_refresh_token(str(USER_ID))

    payload = decode_token(token, "refresh")

    token_id = UUID(payload["jti"])
    family_id = uuid4()

    db = SessionLocal()

    repository = RefreshTokenRepository(db)

    record_created = False
    test_passed = False

    print("Test Token ID:", token_id)
    print("Test Family ID:", family_id)

    try:

        now = datetime.now(timezone.utc)

        record = repository.create(
            token_id=token_id,
            user_id=USER_ID,
            family_id=family_id,
            token_hash=hash_token(token),
            expires_at=now + timedelta(days=7)
        )

        record.created_at = now - timedelta(days=8)
        record.expires_at = now - timedelta(days=1)

        db.commit()

        record_created = True

        print("Expired Database Record: CREATED")

        decode_token(token, "refresh")

        print("JWT Signature and Expiration: VALID")

        request = Request(
            f"{BASE_URL}/refresh",
            data=json.dumps({
                "refresh_token": token
            }).encode("utf-8"),
            headers={
                "Content-Type": "application/json"
            },
            method="POST"
        )

        try:

            with urlopen(request, timeout=30) as response:

                print("Status Code:", response.status)

                print("Stored Token Expiration: FAILED")

        except HTTPError as error:

            print("Status Code:", error.code)

            if error.code == 401:

                test_passed = True

                print("Stored Token Expiration: PASS")

            else:

                print("Stored Token Expiration: FAILED")

    except Exception as error:

        print("Test Execution: FAILED")
        print("Error:", type(error).__name__)

    finally:

        db.rollback()
        db.close()

        print("\nDatabase Session: CLOSED")

        if record_created:

            print("Test Record Cleanup: PENDING")
            print("Maintenance Token ID:", token_id)
            print("Maintenance Family ID:", family_id)

    print("\n" + "=" * 50)

    if test_passed:

        print("STORED TOKEN EXPIRATION TEST: PASSED")

    else:

        print("STORED TOKEN EXPIRATION TEST: FAILED")

    print("=" * 50)

    return 0 if test_passed else 1


if __name__ == "__main__":
    raise SystemExit(main())