from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class SyncOperation(Base):

    __table__ = Table(
        "sync_operations",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )