from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class Activity(Base):

    __table__ = Table(
        "activities",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )