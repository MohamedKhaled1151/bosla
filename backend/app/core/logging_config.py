"""Bosla application logging configuration."""

import logging
import sys


def configure_logging():

    logger = logging.getLogger("bosla")

    logger.setLevel(logging.INFO)

    logger.propagate = False

    if logger.handlers:
        return

    handler = logging.StreamHandler(sys.stdout)

    handler.setFormatter(
        logging.Formatter(
            "%(asctime)s | %(levelname)s | "
            "%(name)s | %(message)s"
        )
    )

    logger.addHandler(handler)
