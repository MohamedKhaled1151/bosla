from fastapi import FastAPI

from app.api.v1.router import api_router


app = FastAPI(
    title="Bosla API",
    version="1.0.0"
)


# Register API Router

app.include_router(
    api_router,
    prefix="/api/v1"
)


# Root Endpoint

@app.get("/")
def root():
    return {"message": "Welcome to Bosla API"}


# Health Endpoint

@app.get("/health")
def health():
    return {"status": "healthy"}


# Global error handling and request logging

from app.core.exceptions import register_exception_handlers
from app.core.middleware import register_middleware
from app.core.logging_config import configure_logging

configure_logging()

register_exception_handlers(app)

register_middleware(app)
