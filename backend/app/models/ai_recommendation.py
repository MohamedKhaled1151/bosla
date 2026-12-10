from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class AIRecommendation(Base):

    __table__ = Table(
        "ai_recommendations",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )