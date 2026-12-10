from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class AIAnalysisRun(Base):

    __table__ = Table(
        "ai_analysis_runs",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )