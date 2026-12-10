from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class SessionPause(Base):

    __table__ = Table(
        "session_pauses",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )