from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class Category(Base):

    __table__ = Table(
        "categories",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )