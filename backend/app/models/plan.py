from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class Plan(Base):

    __table__ = Table(
        "plans",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )