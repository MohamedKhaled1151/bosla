"""Time intelligence request schemas."""

from datetime import date

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    model_validator,
)


class BehaviorAnalysisRequest(BaseModel):

    model_config = ConfigDict(extra="forbid")

    start_date: date
    end_date: date

    @model_validator(mode="after")
    def validate_period(self):

        if self.end_date < self.start_date:
            raise ValueError("Invalid analysis period.")

        if (self.end_date - self.start_date).days > 89:
            raise ValueError(
                "Analysis period cannot exceed 90 days."
            )

        return self
