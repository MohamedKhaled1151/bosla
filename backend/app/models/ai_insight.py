from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class AIInsight(Base):

    __table__ = Table(
        "ai_insights",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )