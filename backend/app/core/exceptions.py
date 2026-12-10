"""Central application exception handling."""

import logging

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.exceptions import RequestValidationError

from starlette.exceptions import HTTPException

from sqlalchemy.exc import (
    IntegrityError,
    OperationalError,
    SQLAlchemyError,
)


logger = logging.getLogger("bosla.exceptions")


def error_response(
    status_code,
    code,
    message,
    request,
    details=None,
    headers=None,
):

    content = {
        "success": False,
        "error": {
            "code": code,
            "message": message,
            "request_id": getattr(
                request.state,
                "request_id",
                None,
            ),
        },
    }

    if details is not None:
        content["error"]["details"] = details

    return JSONResponse(
        status_code=status_code,
        content=content,
        headers=headers,
    )


async def http_exception_handler(
    request: Request,
    exc: HTTPException,
):

    codes = {
        400: "BAD_REQUEST",
        401: "UNAUTHORIZED",
        403: "FORBIDDEN",
        404: "NOT_FOUND",
        405: "METHOD_NOT_ALLOWED",
        409: "CONFLICT",
        422: "VALIDATION_ERROR",
        429: "RATE_LIMIT_EXCEEDED",
        503: "SERVICE_UNAVAILABLE",
    }

    message = (
        exc.detail
        if isinstance(exc.detail, str)
        and exc.status_code < 500
        else "Unable to complete the request."
    )

    return error_response(
        status_code=exc.status_code,
        code=codes.get(
            exc.status_code,
            "HTTP_ERROR",
        ),
        message=message,
        request=request,
        headers=exc.headers,
    )


async def validation_exception_handler(
    request: Request,
    exc: RequestValidationError,
):

    details = [
        {
            "field": ".".join(
                str(part)
                for part in error["loc"]
            ),
            "type": error["type"],
        }
        for error in exc.errors()
    ]

    return error_response(
        status_code=422,
        code="VALIDATION_ERROR",
        message="Request validation failed.",
        request=request,
        details=details,
    )


async def integrity_exception_handler(
    request: Request,
    exc: IntegrityError,
):

    logger.warning("Database integrity conflict.")

    return error_response(
        status_code=409,
        code="DATABASE_CONFLICT",
        message="The operation conflicts with existing data.",
        request=request,
    )


async def operational_exception_handler(
    request: Request,
    exc: OperationalError,
):

    logger.error("Database operation unavailable.")

    return error_response(
        status_code=503,
        code="DATABASE_UNAVAILABLE",
        message="Service temporarily unavailable.",
        request=request,
    )


async def database_exception_handler(
    request: Request,
    exc: SQLAlchemyError,
):

    logger.error("Unexpected database error.")

    return error_response(
        status_code=500,
        code="DATABASE_ERROR",
        message="Unable to complete the operation.",
        request=request,
    )


async def unexpected_exception_handler(
    request: Request,
    exc: Exception,
):

    logger.error(
        "Unhandled error type: %s",
        type(exc).__name__,
    )

    response = error_response(
        status_code=500,
        code="INTERNAL_SERVER_ERROR",
        message="An unexpected error occurred.",
        request=request,
    )

    request_id = getattr(
        request.state,
        "request_id",
        None,
    )

    if request_id:
        response.headers["X-Request-ID"] = request_id

    return response


def register_exception_handlers(app: FastAPI):

    app.add_exception_handler(
        HTTPException,
        http_exception_handler,
    )

    app.add_exception_handler(
        RequestValidationError,
        validation_exception_handler,
    )

    app.add_exception_handler(
        IntegrityError,
        integrity_exception_handler,
    )

    app.add_exception_handler(
        OperationalError,
        operational_exception_handler,
    )

    app.add_exception_handler(
        SQLAlchemyError,
        database_exception_handler,
    )

    app.add_exception_handler(
        Exception,
        unexpected_exception_handler,
    )
