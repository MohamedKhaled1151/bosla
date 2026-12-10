from datetime import datetime, timedelta, timezone
from uuid import uuid4
from typing import Literal
import hashlib

import jwt
from pwdlib import PasswordHash

from app.core.config import settings


password_hash = PasswordHash.recommended()


# Password Hashing

def hash_password(password: str) -> str:
    return password_hash.hash(password)


def verify_password(
    plain_password: str,
    hashed_password: str
) -> bool:

    return password_hash.verify(
        plain_password,
        hashed_password
    )


# JWT Token Generation

def _create_token(
    user_id: str,
    token_type: Literal["access", "refresh"],
    expires_delta: timedelta,
    session_version: int
) -> str:

    now = datetime.now(timezone.utc)

    payload = {
        "sub": str(user_id),
        "sv": session_version,
        "type": token_type,
        "iat": now,
        "exp": now + expires_delta,
        "jti": str(uuid4())
    }

    return jwt.encode(
        payload,
        settings.JWT_SECRET_KEY,
        algorithm=settings.JWT_ALGORITHM
    )


# Access Token

def create_access_token(
    user_id: str,
    session_version: int,
) -> str:

    return _create_token(
        user_id=user_id,
        token_type="access",
        session_version=session_version,
        expires_delta=timedelta(
            minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES
        )
    )


# Refresh Token

def create_refresh_token(
    user_id: str,
    session_version: int,
) -> str:

    return _create_token(
        user_id=user_id,
        token_type="refresh",
        session_version=session_version,
        expires_delta=timedelta(
            days=settings.REFRESH_TOKEN_EXPIRE_DAYS
        )
    )
def hash_token(token: str) -> str:

    return hashlib.sha256(
        token.encode("utf-8")
    ).hexdigest()

# Token Validation

def decode_token(
    token: str,
    expected_type: Literal["access", "refresh"]
) -> dict:

    payload = jwt.decode(
        token,
        settings.JWT_SECRET_KEY,
        algorithms=[settings.JWT_ALGORITHM],
        options={
            "require": [
                "sub",
                "sv",
                "type",
                "iat",
                "exp",
                "jti"
            ]
        }
    )
    

    if (
        type(payload["sv"]) is not int
        or payload["sv"] < 1
    ):
        raise jwt.InvalidTokenError(
            "Invalid session version"
        )

    if payload["type"] != expected_type:
        raise jwt.InvalidTokenError(
            "Invalid token type"
        )
    

    return payload