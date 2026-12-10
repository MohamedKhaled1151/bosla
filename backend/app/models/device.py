from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class Device(Base):

    __table__ = Table(
        "devices",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )