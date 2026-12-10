from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class PresenceCheck(Base):

    __table__ = Table(
        "presence_checks",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )