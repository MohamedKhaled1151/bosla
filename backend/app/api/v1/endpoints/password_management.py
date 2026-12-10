"""Password recovery and management endpoints."""

import logging

from fastapi import (
    APIRouter,
    Depends,
    HTTPException,
    Request,
)

from sqlalchemy.orm import Session

from app.api.dependencies import (
    get_db,
    get_current_user,
)

from app.api.v1.endpoints.email_verification import (
    get_client_ip,
)

from app.models.user import User
from app.core.email import EmailDeliveryError

from app.schemas.password_reset import (
    ForgotPasswordRequest,
    ResetPasswordRequest,
    ChangePasswordRequest,
    PasswordActionResponse,
)

from app.services.password_reset_service import (
    PasswordResetService,
)


router = APIRouter(prefix="/password")

logger = logging.getLogger(__name__)


@router.post(
    "/forgot",
    response_model=PasswordActionResponse,
    status_code=202,
)
def forgot_password(
    payload: ForgotPasswordRequest,
    request: Request,
    db: Session = Depends(get_db),
):

    service = PasswordResetService(db)

    try:

        service.request_reset(
            email=str(payload.email),
            ip=get_client_ip(request),
            user_agent=request.headers.get("user-agent"),
        )

    except EmailDeliveryError:

        logger.warning("Password reset email delivery failed.")

    return PasswordActionResponse(
        message=(
            "If the account is eligible, "
            "a password reset code will be sent."
        )
    )


@router.post(
    "/reset",
    response_model=PasswordActionResponse,
)
def reset_password(
    payload: ResetPasswordRequest,
    request: Request,
    db: Session = Depends(get_db),
):

    service = PasswordResetService(db)

    success = service.reset_password(
        email=str(payload.email),
        otp=payload.otp,
        new_password=payload.new_password,
        ip=get_client_ip(request),
        user_agent=request.headers.get("user-agent"),
    )

    if not success:

        raise HTTPException(
            status_code=400,
            detail="Invalid or expired reset code.",
        )

    return PasswordActionResponse(
        message="Password reset successfully."
    )


@router.post(
    "/change",
    response_model=PasswordActionResponse,
)
def change_password(
    payload: ChangePasswordRequest,
    request: Request,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    service = PasswordResetService(db)

    success = service.change_password(
        user_id=current_user.id,
        current_password=payload.current_password,
        new_password=payload.new_password,
        ip=get_client_ip(request),
        user_agent=request.headers.get("user-agent"),
    )

    if not success:

        raise HTTPException(
            status_code=400,
            detail="Unable to change password.",
        )

    return PasswordActionResponse(
        message="Password changed successfully."
    )
