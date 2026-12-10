from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class UserPlanningPreferences(Base):

    __table__ = Table(
        "user_planning_preferences",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )