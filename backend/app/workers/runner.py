"""Bosla background worker process."""

import time
from app.workers.push_worker import PushWorker
import logging

from sqlalchemy import create_engine

from app.core.config import settings
from app.core.logging_config import configure_logging

from app.workers.presence_worker import PresenceWorker

from app.workers.notification_worker import (
    NotificationWorker,
)


logger = logging.getLogger("bosla.worker")

POLL_INTERVAL_SECONDS = 15


def main():

    configure_logging()

    engine = create_engine(
        settings.DATABASE_URL,
        pool_pre_ping=True,
        hide_parameters=True,
    )

    presence = PresenceWorker(engine)
    notifications = NotificationWorker(engine)
    push = PushWorker(engine)

    logger.info("Bosla background worker started.")

    try:

        while True:

            started = time.monotonic()

            try:

                result = presence.run_once()

                logger.info(
                    "Presence worker: %s",
                    result,
                )

            except Exception as error:

                logger.error(
                    "Presence cycle failed: %s",
                    type(error).__name__,
                )

            try:

                result = notifications.run_once()

                logger.info(
                    "Notification worker: %s",
                    result,
                )

            except Exception as error:

                logger.error(
                    "Notification cycle failed: %s",
                    type(error).__name__,
                )

            try:

                result = push.run_once()

                logger.info("Push worker: %s", result)

            except Exception as error:

                logger.error(
                    "Push cycle failed: %s",
                    type(error).__name__,
                )

            elapsed = time.monotonic() - started

            time.sleep(
                max(0, POLL_INTERVAL_SECONDS - elapsed)
            )

    except KeyboardInterrupt:

        logger.info("Bosla background worker stopped.")

    finally:

        engine.dispose()


if __name__ == "__main__":
    main()
