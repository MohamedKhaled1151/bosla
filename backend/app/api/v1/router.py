from fastapi import APIRouter

from app.api.v1.endpoints import auth
from app.api.v1.endpoints import users
from app.api.v1.endpoints import productivity
from app.api.v1.endpoints import focus
from app.api.v1.endpoints import planner
from app.api.v1.endpoints import dashboard
from app.api.v1.endpoints import ai
from app.api.v1.endpoints import connectivity


api_router = APIRouter()

api_router.include_router(auth.router)
api_router.include_router(users.router)
api_router.include_router(productivity.router)
api_router.include_router(focus.router)
api_router.include_router(planner.router)
api_router.include_router(dashboard.router)
api_router.include_router(ai.router)
api_router.include_router(connectivity.router)