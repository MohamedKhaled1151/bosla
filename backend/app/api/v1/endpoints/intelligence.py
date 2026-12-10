"""Behavior intelligence and adaptive planning endpoints."""

from uuid import UUID

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User

from app.schemas.intelligence import BehaviorAnalysisRequest

from app.services.intelligence_service import (
    IntelligenceService,
)


router = APIRouter()


@router.post("/analysis/behavior", status_code=201)
def analyze_behavior(
    payload: BehaviorAnalysisRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return IntelligenceService(db).analyze(
        user.id,
        payload,
    )


@router.post("/recommendations/{recommendation_id}/apply")
def apply_recommendation(
    recommendation_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return IntelligenceService(db).apply_recommendation(
        user.id,
        recommendation_id,
    )
