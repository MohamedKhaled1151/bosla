"""Request identification and safe application logging."""

import logging
import time

from uuid import uuid4

from fastapi import FastAPI, Request


logger = logging.getLogger("bosla.requests")


def register_middleware(app: FastAPI):

    @app.middleware("http")
    async def request_context(
        request: Request,
        call_next,
    ):

        request_id = str(uuid4())

        request.state.request_id = request_id

        started_at = time.perf_counter()

        status_code = 500

        try:

            response = await call_next(request)

            status_code = response.status_code

            response.headers["X-Request-ID"] = request_id

            return response

        finally:

            duration = (
                time.perf_counter() - started_at
            ) * 1000

            route = request.scope.get("route")

            route_path = getattr(
                route,
                "path",
                "unmatched",
            )

            logger.info(
                "request_id=%s method=%s route=%s "
                "status=%s duration_ms=%.2f",
                request_id,
                request.method,
                route_path,
                status_code,
                duration,
            )
