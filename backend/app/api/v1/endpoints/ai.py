from uuid import UUID

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User

from app.schemas.ai import (
    GeneratePlanRequest,
    RecommendationResponseRequest,
)

from app.services.ai_service import AIService


router = APIRouter(
    prefix="/ai",
    tags=["AI Planning"],
)


@router.post(
    "/plans/generate",
    status_code=201,
)
def generate_plan(
    request: GeneratePlanRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return AIService(db).generate_plan(
        user.id,
        request,
    )


@router.get("/insights")
def get_insights(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return AIService(db).insights(user.id)


@router.get("/recommendations")
def get_recommendations(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return AIService(db).recommendations(
        user.id
    )


@router.patch(
    "/recommendations/{recommendation_id}"
)
def respond_recommendation(
    recommendation_id: UUID,
    request: RecommendationResponseRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return AIService(db).respond(
        user.id,
        recommendation_id,
        request,
    )


@router.get("/analysis/history")
def get_analysis_history(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return AIService(db).analysis_history(
        user.id
    )


from app.api.v1.endpoints.intelligence import (
    router as intelligence_router,
)

router.include_router(intelligence_router)
