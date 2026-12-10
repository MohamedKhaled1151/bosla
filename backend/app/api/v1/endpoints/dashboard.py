from datetime import date, timedelta

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.api.dependencies import get_current_user
from app.db.session import get_db
from app.models.user import User

from app.services.dashboard_service import (
    DashboardService,
)


router = APIRouter(
    tags=["Dashboard & Analytics"],
)


@router.get("/dashboard/home")
def get_home(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return DashboardService(db).home(
        user.id
    )


@router.get("/analytics/today")
def get_today(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    service = DashboardService(db)

    return service.daily(
        user.id,
        service.today(user.id),
    )


@router.get("/analytics/daily")
def get_daily(
    day: date,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return DashboardService(db).daily(
        user.id, day
    )


@router.get("/analytics/weekly")
def get_weekly(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    service = DashboardService(db)

    end = service.today(user.id)

    start = end - timedelta(days=6)

    return {
        "start_date": start,
        "end_date": end,
        "summary": service.summary(
            user.id, start, end
        ),
        "days": service.history(
            user.id, start, end
        ),
    }


@router.get("/analytics/history")
def get_history(
    start: date,
    end: date,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return DashboardService(db).history(
        user.id, start, end
    )


@router.get("/analytics/summary")
def get_summary(
    start: date,
    end: date,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return DashboardService(db).summary(
        user.id, start, end
    )


@router.get("/analytics/activities")
def get_activity_breakdown(
    start: date,
    end: date,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):

    return DashboardService(
        db
    ).activity_breakdown(
        user.id, start, end
    )