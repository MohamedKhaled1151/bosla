from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class UserAuthProvider(Base):

    __table__ = Table(
        "user_auth_providers",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )