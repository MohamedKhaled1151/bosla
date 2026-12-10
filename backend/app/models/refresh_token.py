from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class RefreshToken(Base):

    __table__ = Table(
        "refresh_tokens",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )