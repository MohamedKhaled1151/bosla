from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class PlanItem(Base):

    __table__ = Table(
        "plan_items",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )