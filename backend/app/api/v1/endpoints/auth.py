from uuid import UUID
import logging

from fastapi import Request
from app.services.auth_guard_service import AuthGuardService

logger = logging.getLogger("bosla.auth")


import jwt

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.db.session import get_db
from app.api.dependencies import get_current_user
from app.core.security import decode_token, hash_token
from app.models.user import User

from app.schemas.auth import (
    RegisterRequest,
    LoginRequest,
    RefreshTokenRequest,
    UserResponse,
    TokenResponse,
)

from app.services.auth_service import (
    AuthService,
    EmailAlreadyExistsError,
    InvalidCredentialsError,
    InvalidRefreshTokenError,
)

from app.repositories.refresh_token_repository import (
    RefreshTokenRepository,
)


router = APIRouter(
    prefix="/auth",
    tags=["Authentication"],
)



def record_auth_result(guard, admission, outcome):

    try:

        guard.record(admission, outcome)

    except Exception as error:

        logger.error(
            "Authentication audit failed. type=%s",
            type(error).__name__,
        )


# Register Endpoint

@router.post(
    "/register",
    response_model=UserResponse,
    status_code=status.HTTP_201_CREATED,
)
def register(
    data: RegisterRequest,
    request: Request,
    db: Session = Depends(get_db),
):

    guard = AuthGuardService(db)

    admission = guard.reserve(
        "registration",
        data.email,
        request.client.host if request.client else None,
    )

    service = AuthService(db)

    try:

        result = service.register(data)

    except EmailAlreadyExistsError:

        record_auth_result(
            guard, admission, "failure"
        )

        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Email already registered",
        ) from None


    record_auth_result(
        guard, admission, "success"
    )

    return result


# Login Endpoint

@router.post(
    "/login",
    response_model=TokenResponse,
    status_code=status.HTTP_200_OK,
)
def login(
    data: LoginRequest,
    request: Request,
    db: Session = Depends(get_db),
):

    guard = AuthGuardService(db)

    admission = guard.reserve(
        "login",
        data.email,
        request.client.host if request.client else None,
    )

    service = AuthService(db)

    try:

        result = service.login(data)

    except InvalidCredentialsError:

        record_auth_result(
            guard, admission, "failure"
        )

        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
            headers={"WWW-Authenticate": "Bearer"},
        ) from None


    record_auth_result(
        guard, admission, "success"
    )

    return result


# Refresh Token Endpoint

@router.post(
    "/refresh",
    response_model=TokenResponse,
    status_code=status.HTTP_200_OK,
)
def refresh(
    data: RefreshTokenRequest,
    request: Request,
    db: Session = Depends(get_db),
):

    guard = AuthGuardService(db)

    admission = guard.reserve(
        "token_refresh",
        hash_token(data.refresh_token),
        request.client.host if request.client else None,
    )

    service = AuthService(db)

    try:

        result = service.refresh(
            data.refresh_token
        )

    except InvalidRefreshTokenError:

        record_auth_result(
            guard, admission, "failure"
        )

        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired refresh token",
            headers={"WWW-Authenticate": "Bearer"},
        ) from None


    record_auth_result(
        guard, admission, "success"
    )

    return result


# Current User Endpoint

@router.get(
    "/me",
    response_model=UserResponse,
)
def get_me(
    current_user: User = Depends(get_current_user),
):

    return current_user


# Logout Endpoint

@router.post(
    "/logout",
    status_code=status.HTTP_200_OK,
)
def logout(
    request: RefreshTokenRequest,
    db: Session = Depends(get_db),
):

    unauthorized = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Invalid or expired refresh token",
        headers={"WWW-Authenticate": "Bearer"},
    )

    try:

        payload = decode_token(
            request.refresh_token,
            "refresh",
        )

        user_id = UUID(payload["sub"])
        token_id = UUID(payload["jti"])

    except (
        jwt.InvalidTokenError,
        ValueError,
        KeyError,
        TypeError,
    ):

        raise unauthorized from None

    repository = RefreshTokenRepository(db)

    try:

        token_hash = hash_token(
            request.refresh_token
        )

        token = repository.get_by_hash(
            token_hash
        )

        if token is None:
            raise unauthorized

        family_id = token.family_id

        repository.lock_family(family_id)

        token = repository.get_by_hash(
            token_hash,
            for_update=True,
        )

        if (
            token is None
            or token.id != token_id
            or token.user_id != user_id
            or token.family_id != family_id
        ):

            raise unauthorized

        repository.revoke_family(family_id)

        db.commit()

        return {
            "message": "Logged out successfully"
        }

    except Exception:

        db.rollback()
        raise


# Email verification integration

from app.api.v1.endpoints.email_verification import (
    router as email_verification_router,
)

router.include_router(email_verification_router)


from app.api.v1.endpoints.password_management import (
    router as password_management_router,
)

router.include_router(password_management_router)


from app.api.v1.endpoints.account_management import (
    router as account_management_router,
)

router.include_router(account_management_router)
