from datetime import date
from typing import Literal

from pydantic import BaseModel, ConfigDict


class GeneratePlanRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    start_date: date

    plan_type: Literal[
        "daily",
        "weekly",
    ] = "daily"


class RecommendationResponseRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    status: Literal[
        "accepted",
        "rejected",
    ]