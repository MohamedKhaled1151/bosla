from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class UserRoutine(Base):

    __table__ = Table(
        "user_routines",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )