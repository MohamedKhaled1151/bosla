from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class Task(Base):

    __table__ = Table(
        "tasks",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )