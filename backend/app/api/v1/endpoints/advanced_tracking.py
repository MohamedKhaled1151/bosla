"""Advanced focus and time tracking endpoints."""

from uuid import UUID

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User

from app.schemas.advanced_tracking import (
    ManualSessionRequest,
)

from app.services.advanced_tracking_service import (
    AdvancedTrackingService,
)


router = APIRouter()


@router.post("/manual", status_code=201)
def create_manual_session(
    payload: ManualSessionRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return AdvancedTrackingService(db).create_manual_session(
        user.id,
        payload,
    )


@router.get("/recovery")
def recover_session(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return AdvancedTrackingService(db).recover_session(
        user.id
    )


@router.get("/sessions/{session_id}/duration")
def session_duration(
    session_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return AdvancedTrackingService(db).session_duration(
        user.id,
        session_id,
    )


@router.post("/sessions/{session_id}/presence/tick")
def presence_tick(
    session_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return AdvancedTrackingService(db).presence_tick(
        user.id,
        session_id,
    )
