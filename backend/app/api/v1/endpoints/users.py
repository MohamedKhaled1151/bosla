from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User

from app.schemas.user import (
    ProfileUpdate,
    ProfileResponse,
    PreferencesUpdate,
    PreferencesResponse,
    PlanningPreferencesUpdate,
    PlanningPreferencesResponse,
    InitialSetupRequest,
)

from app.services.profile_service import ProfileService

router = APIRouter(
    prefix="/users",
    tags=["Users"],
)

@router.get(
    "/profile",
    response_model=ProfileResponse,
)
def get_profile(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProfileService(db).get(
        "user_profiles",
        user.id,
    )

@router.patch(
    "/profile",
    response_model=ProfileResponse,
)
def update_profile(
    request: ProfileUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProfileService(db).update(
        "user_profiles",
        user.id,
        request,
    )

@router.get(
    "/preferences",
    response_model=PreferencesResponse,
)
def get_preferences(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProfileService(db).get(
        "user_preferences",
        user.id,
    )

@router.patch(
    "/preferences",
    response_model=PreferencesResponse,
)
def update_preferences(
    request: PreferencesUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProfileService(db).update(
        "user_preferences",
        user.id,
        request,
    )

@router.get(
    "/planning-preferences",
    response_model=PlanningPreferencesResponse,
)
def get_planning_preferences(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProfileService(db).get(
        "user_planning_preferences",
        user.id,
    )

@router.patch(
    "/planning-preferences",
    response_model=PlanningPreferencesResponse,
)
def update_planning_preferences(
    request: PlanningPreferencesUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProfileService(db).update(
        "user_planning_preferences",
        user.id,
        request,
    )

@router.post("/setup")
def initial_setup(
    request: InitialSetupRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return ProfileService(db).initial_setup(
        user.id,
        request,
    )