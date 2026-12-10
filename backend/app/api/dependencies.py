from uuid import UUID

import jwt

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials
from fastapi.security import HTTPBearer

from sqlalchemy.orm import Session

from app.core.security import decode_token
from app.core.account_policy import can_access_account

from app.db.session import get_db
from app.models.user import User
from app.repositories.user_repository import UserRepository


bearer_scheme = HTTPBearer(auto_error=False)


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(
        bearer_scheme
    ),
    db: Session = Depends(get_db),
) -> User:

    unauthorized = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Invalid or expired access token",
        headers={"WWW-Authenticate": "Bearer"},
    )

    if credentials is None:
        raise unauthorized

    try:

        payload = decode_token(
            credentials.credentials,
            "access",
        )

        user_id = UUID(payload["sub"])

    except (
        jwt.InvalidTokenError,
        ValueError,
        KeyError,
        TypeError,
        AttributeError,
    ):

        raise unauthorized from None

    user = UserRepository(db).get_by_id(user_id)

    if (
        user is None
        or not can_access_account(
            status=user.status,
            email_verified_at=user.email_verified_at,
            deleted_at=user.deleted_at,
        )
    ):

        raise unauthorized

    if payload["sv"] != user.session_version:
        raise unauthorized

    return user
