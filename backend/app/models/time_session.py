from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class TimeSession(Base):

    __table__ = Table(
        "time_sessions",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )