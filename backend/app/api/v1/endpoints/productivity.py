from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User

from app.schemas.productivity import (
    CategoryCreate,
    CategoryUpdate,
    CategoryResponse,
    ActivityCreate,
    ActivityUpdate,
    ActivityResponse,
    GoalCreate,
    GoalUpdate,
    GoalResponse,
    TaskCreate,
    TaskUpdate,
    TaskResponse,
)

from app.services.productivity_service import (
    ProductivityService,
)


router = APIRouter()


# ==================================================
# Categories Endpoints
# ==================================================


@router.get(
    "/categories",
    tags=["Categories"],
    response_model=list[CategoryResponse],
)
def list_categories(
    limit: int = Query(100, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).list_all(
        "categories",
        user.id,
        limit,
        offset,
    )


@router.get(
    "/categories/{entity_id}",
    tags=["Categories"],
    response_model=CategoryResponse,
)
def get_category(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).get(
        "categories",
        user.id,
        entity_id,
    )


@router.post(
    "/categories",
    tags=["Categories"],
    response_model=CategoryResponse,
    status_code=201,
)
def create_category(
    request: CategoryCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).create(
        "categories",
        user.id,
        request,
    )


@router.patch(
    "/categories/{entity_id}",
    tags=["Categories"],
    response_model=CategoryResponse,
)
def update_category(
    entity_id: UUID,
    request: CategoryUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).update(
        "categories",
        user.id,
        entity_id,
        request,
    )


@router.delete(
    "/categories/{entity_id}",
    tags=["Categories"],
)
def delete_category(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).delete(
        "categories",
        user.id,
        entity_id,
    )


# ==================================================
# Activities Endpoints
# ==================================================


@router.get(
    "/activities",
    tags=["Activities"],
    response_model=list[ActivityResponse],
)
def list_activities(
    limit: int = Query(100, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).list_all(
        "activities",
        user.id,
        limit,
        offset,
    )


@router.get(
    "/activities/{entity_id}",
    tags=["Activities"],
    response_model=ActivityResponse,
)
def get_activity(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).get(
        "activities",
        user.id,
        entity_id,
    )


@router.post(
    "/activities",
    tags=["Activities"],
    response_model=ActivityResponse,
    status_code=201,
)
def create_activity(
    request: ActivityCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).create(
        "activities",
        user.id,
        request,
    )


@router.patch(
    "/activities/{entity_id}",
    tags=["Activities"],
    response_model=ActivityResponse,
)
def update_activity(
    entity_id: UUID,
    request: ActivityUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).update(
        "activities",
        user.id,
        entity_id,
        request,
    )


@router.delete(
    "/activities/{entity_id}",
    tags=["Activities"],
)
def delete_activity(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).delete(
        "activities",
        user.id,
        entity_id,
    )


# ==================================================
# Goals Endpoints
# ==================================================


@router.get(
    "/goals",
    tags=["Goals"],
    response_model=list[GoalResponse],
)
def list_goals(
    limit: int = Query(100, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).list_all(
        "goals",
        user.id,
        limit,
        offset,
    )


@router.get(
    "/goals/{entity_id}",
    tags=["Goals"],
    response_model=GoalResponse,
)
def get_goal(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).get(
        "goals",
        user.id,
        entity_id,
    )


@router.post(
    "/goals",
    tags=["Goals"],
    response_model=GoalResponse,
    status_code=201,
)
def create_goal(
    request: GoalCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).create(
        "goals",
        user.id,
        request,
    )


@router.patch(
    "/goals/{entity_id}",
    tags=["Goals"],
    response_model=GoalResponse,
)
def update_goal(
    entity_id: UUID,
    request: GoalUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).update(
        "goals",
        user.id,
        entity_id,
        request,
    )


@router.delete(
    "/goals/{entity_id}",
    tags=["Goals"],
)
def delete_goal(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).delete(
        "goals",
        user.id,
        entity_id,
    )


# ==================================================
# Tasks Endpoints
# ==================================================


@router.get(
    "/tasks",
    tags=["Tasks"],
    response_model=list[TaskResponse],
)
def list_tasks(
    limit: int = Query(100, ge=1, le=200),
    offset: int = Query(0, ge=0),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).list_all(
        "tasks",
        user.id,
        limit,
        offset,
    )


@router.get(
    "/tasks/{entity_id}",
    tags=["Tasks"],
    response_model=TaskResponse,
)
def get_task(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).get(
        "tasks",
        user.id,
        entity_id,
    )


@router.post(
    "/tasks",
    tags=["Tasks"],
    response_model=TaskResponse,
    status_code=201,
)
def create_task(
    request: TaskCreate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).create(
        "tasks",
        user.id,
        request,
    )


@router.patch(
    "/tasks/{entity_id}",
    tags=["Tasks"],
    response_model=TaskResponse,
)
def update_task(
    entity_id: UUID,
    request: TaskUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).update(
        "tasks",
        user.id,
        entity_id,
        request,
    )


@router.delete(
    "/tasks/{entity_id}",
    tags=["Tasks"],
)
def delete_task(
    entity_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProductivityService(db).delete(
        "tasks",
        user.id,
        entity_id,
    )