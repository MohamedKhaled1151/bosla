"""Multi-device synchronization endpoints."""

from uuid import UUID

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User

from app.schemas.synchronization import (
    TaskSyncRequest,
    SessionSyncRequest,
)

from app.services.synchronization_service import (
    SynchronizationService,
)

from app.services.advanced_tracking_service import (
    AdvancedTrackingService,
)


router = APIRouter()


@router.post(
    "/sync/tasks",
    tags=["Synchronization"],
)
def synchronize_task(
    payload: TaskSyncRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return SynchronizationService(db).execute(
        user.id,
        payload,
        "task",
    )


@router.post(
    "/sync/sessions",
    tags=["Synchronization"],
)
def synchronize_session(
    payload: SessionSyncRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return SynchronizationService(db).execute(
        user.id,
        payload,
        "time_session",
    )


@router.get(
    "/devices/{device_id}/state",
    tags=["Devices"],
)
def device_state(
    device_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    service = SynchronizationService(db)

    device = service._device(
        user.id,
        device_id,
    )

    state = AdvancedTrackingService(db).recover_session(
        user.id
    )

    return {
        "device": device,
        **state,
    }
