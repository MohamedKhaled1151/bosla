"""Email verification API endpoints."""

import logging
from ipaddress import ip_address

from fastapi import APIRouter, Depends, Request, HTTPException
from sqlalchemy.orm import Session

from app.api.dependencies import get_db
from app.core.email import EmailDeliveryError

from app.schemas.email_verification import (
    VerificationRequest,
    VerificationResponse,
    VerifyEmailRequest,
    VerifyEmailResponse,
)

from app.services.email_verification_service import (
    EmailVerificationService,
)


router = APIRouter(
    prefix="/email",
)

logger = logging.getLogger(__name__)

def get_client_ip(request: Request) -> str:

    if request.client is None:
        raise HTTPException(
            status_code=400,
            detail="Invalid client address.",
        )

    try:

        address = ip_address(request.client.host)

        if address.version == 6:
            address = address.ipv4_mapped or address

        return str(address)

    except ValueError:

        raise HTTPException(
            status_code=400,
            detail="Invalid client address.",
        ) from None



@router.post(
    "/request",
    response_model=VerificationResponse,
    status_code=202,
    summary="Request email verification code",
)
def request_verification(
    payload: VerificationRequest,
    request: Request,
    db: Session = Depends(get_db),
):

    service = EmailVerificationService(db)

    ip_address = get_client_ip(request)

    try:

        service.request_verification(
            email=str(payload.email),
            ip_address=ip_address,
            user_agent=request.headers.get("user-agent"),
        )

    except EmailDeliveryError:

        logger.warning(
            "Verification email delivery failed."
        )

    return VerificationResponse(
        message=(
            "If the account is eligible, "
            "a verification code will be sent."
        )
    )


@router.post(
    "/verify",
    response_model=VerifyEmailResponse,
    summary="Verify email address",
)
def verify_email(
    payload: VerifyEmailRequest,
    request: Request,
    db: Session = Depends(get_db),
):

    service = EmailVerificationService(db)

    ip_address = get_client_ip(request)

    verified = service.verify_email(
        email=str(payload.email),
        otp=payload.otp,
        ip_address=ip_address,
        user_agent=request.headers.get("user-agent"),
    )

    if not verified:

        raise HTTPException(
            status_code=400,
            detail="Invalid or expired verification code.",
        )

    return VerifyEmailResponse(
        verified=True,
        message="Email verified successfully.",
    )
