from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User

from app.schemas.focus import (
    FocusStartRequest,
    FocusPauseRequest,
    FocusEndRequest,
    PresenceCreateRequest,
    PresenceResponseRequest,
)

from app.services.focus_service import FocusService


router = APIRouter(
    prefix="/focus",
    tags=["Focus & Presence"],
)


@router.get("/sessions")
def list_sessions(
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).list_sessions(
        user.id, limit, offset
    )


@router.get("/active")
def active_session(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).active_session(user.id)


@router.post("/start", status_code=201)
def start_session(
    request: FocusStartRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).start(user.id, request)


@router.get("/sessions/{session_id}")
def get_session(
    session_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).get_session(
        user.id, session_id
    )


@router.post("/sessions/{session_id}/pause")
def pause_session(
    session_id: UUID,
    request: FocusPauseRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).pause(
        user.id, session_id, request
    )


@router.post("/sessions/{session_id}/resume")
def resume_session(
    session_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).resume(
        user.id, session_id
    )


@router.post("/sessions/{session_id}/end")
def end_session(
    session_id: UUID,
    request: FocusEndRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).end(
        user.id, session_id, request
    )


@router.get("/sessions/{session_id}/pauses")
def list_pauses(
    session_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).list_pauses(
        user.id, session_id
    )


@router.post(
    "/sessions/{session_id}/presence",
    status_code=201,
)
def create_presence(
    session_id: UUID,
    request: PresenceCreateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).create_presence(
        user.id, session_id, request
    )


@router.get("/sessions/{session_id}/presence")
def list_presence(
    session_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).list_presence(
        user.id, session_id
    )


@router.post(
    "/sessions/{session_id}/presence/{presence_id}/respond"
)
def respond_presence(
    session_id: UUID,
    presence_id: UUID,
    request: PresenceResponseRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return FocusService(db).respond_presence(
        user.id,
        session_id,
        presence_id,
        request,
    )


# Advanced time tracking integration

from app.api.v1.endpoints.advanced_tracking import (
    router as advanced_tracking_router,
)

router.include_router(advanced_tracking_router)
