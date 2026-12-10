"""Account management API endpoints."""

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field, ConfigDict
from sqlalchemy.orm import Session

from app.api.dependencies import get_db, get_current_user
from app.models.user import User

from app.services.account_management_service import (
    AccountManagementService,
)


router = APIRouter()


class AccountConfirmationRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    password: str = Field(
        min_length=1,
        max_length=128,
    )


class AccountActionResponse(BaseModel):

    message: str


def execute_action(
    db,
    current_user,
    action,
    password=None,
):

    service = AccountManagementService(db)

    success = service.execute(
        user_id=current_user.id,
        session_version=current_user.session_version,
        action=action,
        password=password,
    )

    if not success:

        raise HTTPException(
            status_code=400,
            detail="Unable to complete account action.",
        )


@router.post(
    "/logout-all",
    response_model=AccountActionResponse,
)
def logout_all(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    execute_action(
        db,
        current_user,
        "logout_all",
    )

    return AccountActionResponse(
        message="All sessions revoked successfully."
    )


@router.post(
    "/account/deactivate",
    response_model=AccountActionResponse,
)
def deactivate_account(
    payload: AccountConfirmationRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    execute_action(
        db,
        current_user,
        "deactivate",
        payload.password,
    )

    return AccountActionResponse(
        message="Account deactivated successfully."
    )


@router.post(
    "/account/delete",
    response_model=AccountActionResponse,
)
def delete_account(
    payload: AccountConfirmationRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    execute_action(
        db,
        current_user,
        "delete",
        payload.password,
    )

    return AccountActionResponse(
        message="Account deleted successfully."
    )
