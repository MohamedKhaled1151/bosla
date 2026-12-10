from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import AwareDatetime
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User

from app.schemas.planner import (
    PlanCreate,
    PlanUpdate,
    PlanItemCreate,
    PlanItemUpdate,
    RoutineCreate,
    RoutineUpdate,
)

from app.services.planner_service import PlannerService


router = APIRouter(
    prefix="/planner",
)


# ==================================================
# Plans Endpoints
# ==================================================


@router.get("/plans", tags=["Plans"])
def list_plans(
    limit: int = Query(100, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).list_all(
        "plans", user.id, limit, offset
    )


@router.get("/plans/{entity_id}", tags=["Plans"])
def get_plan(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).get(
        "plans", user.id, entity_id
    )


@router.post(
    "/plans",
    tags=["Plans"],
    status_code=201,
)
def create_plan(
    request: PlanCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).create(
        "plans", user.id, request
    )


@router.patch("/plans/{entity_id}", tags=["Plans"])
def update_plan(
    entity_id: UUID,
    request: PlanUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).update(
        "plans", user.id, entity_id, request
    )


@router.delete("/plans/{entity_id}", tags=["Plans"])
def delete_plan(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).delete(
        "plans", user.id, entity_id
    )


# ==================================================
# Plan Items Endpoints
# ==================================================


@router.get("/items", tags=["Plan Items"])
def list_plan_items(
    limit: int = Query(100, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).list_all(
        "plan_items", user.id, limit, offset
    )


@router.get(
    "/items/{entity_id}",
    tags=["Plan Items"],
)
def get_plan_item(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).get(
        "plan_items", user.id, entity_id
    )


@router.post(
    "/items",
    tags=["Plan Items"],
    status_code=201,
)
def create_plan_item(
    request: PlanItemCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).create(
        "plan_items", user.id, request
    )


@router.patch(
    "/items/{entity_id}",
    tags=["Plan Items"],
)
def update_plan_item(
    entity_id: UUID,
    request: PlanItemUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).update(
        "plan_items",
        user.id,
        entity_id,
        request,
    )


@router.delete(
    "/items/{entity_id}",
    tags=["Plan Items"],
)
def delete_plan_item(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).delete(
        "plan_items", user.id, entity_id
    )


# ==================================================
# User Routines Endpoints
# ==================================================


@router.get("/routines", tags=["User Routines"])
def list_routines(
    limit: int = Query(100, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).list_all(
        "user_routines", user.id, limit, offset
    )


@router.get(
    "/routines/{entity_id}",
    tags=["User Routines"],
)
def get_routine(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).get(
        "user_routines", user.id, entity_id
    )


@router.post(
    "/routines",
    tags=["User Routines"],
    status_code=201,
)
def create_routine(
    request: RoutineCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).create(
        "user_routines", user.id, request
    )


@router.patch(
    "/routines/{entity_id}",
    tags=["User Routines"],
)
def update_routine(
    entity_id: UUID,
    request: RoutineUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).update(
        "user_routines",
        user.id,
        entity_id,
        request,
    )


@router.delete(
    "/routines/{entity_id}",
    tags=["User Routines"],
)
def delete_routine(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).delete(
        "user_routines", user.id, entity_id
    )


# ==================================================
# Planner Timeline Endpoint
# ==================================================


@router.get(
    "/plans/{plan_id}/timeline",
    tags=["Planner Timeline"],
)
def get_timeline(
    plan_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).plan_timeline(
        user.id, plan_id
    )


# ==================================================
# Calendar Endpoint
# ==================================================


@router.get(
    "/calendar",
    tags=["Calendar"],
)
def get_calendar(
    start: AwareDatetime,
    end: AwareDatetime,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return PlannerService(db).calendar(
        user.id, start, end
    )