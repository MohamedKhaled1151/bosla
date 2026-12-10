from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User

from app.schemas.connectivity import (
    DeviceRegisterRequest,
    DeviceUpdateRequest,
    SyncOperationRequest,
)

from app.services.connectivity_service import (
    ConnectivityService,
)


router = APIRouter()


@router.get(
    "/notifications",
    tags=["Notifications"],
)
def get_notifications(
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(
        db
    ).notifications(
        user.id, limit, offset
    )


@router.get(
    "/notifications/unread-count",
    tags=["Notifications"],
)
def get_unread_count(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(
        db
    ).unread_count(user.id)


@router.patch(
    "/notifications/read-all",
    tags=["Notifications"],
)
def mark_all_read(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(
        db
    ).mark_all_read(user.id)


@router.patch(
    "/notifications/{notification_id}/read",
    tags=["Notifications"],
)
def mark_notification_read(
    notification_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(
        db
    ).mark_read(
        user.id, notification_id
    )


@router.get(
    "/devices",
    tags=["Devices"],
)
def get_devices(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(db).devices(
        user.id
    )


@router.post(
    "/devices/register",
    tags=["Devices"],
)
def register_device(
    request: DeviceRegisterRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(
        db
    ).register_device(user.id, request)


@router.patch(
    "/devices/{device_id}",
    tags=["Devices"],
)
def update_device(
    device_id: UUID,
    request: DeviceUpdateRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(
        db
    ).update_device(
        user.id, device_id, request
    )


@router.delete(
    "/devices/{device_id}",
    tags=["Devices"],
)
def deactivate_device(
    device_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(
        db
    ).deactivate_device(
        user.id, device_id
    )


@router.post(
    "/devices/{device_id}/heartbeat",
    tags=["Devices"],
)
def device_heartbeat(
    device_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(
        db
    ).heartbeat(
        user.id, device_id
    )


@router.post(
    "/sync/operations",
    tags=["Synchronization"],
)
def queue_sync_operation(
    request: SyncOperationRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(
        db
    ).queue_sync(user.id, request)


@router.get(
    "/sync/operations",
    tags=["Synchronization"],
)
def get_sync_operations(
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ConnectivityService(
        db
    ).sync_history(
        user.id, limit, offset
    )


from app.api.v1.endpoints.synchronization import (
    router as synchronization_router,
)

router.include_router(synchronization_router)
