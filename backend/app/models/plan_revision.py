from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class PlanRevision(Base):

    __table__ = Table(
        "plan_revisions",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )