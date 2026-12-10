from sqlalchemy import Table

from app.db.base import Base
from app.db.session import engine


class NotificationDelivery(Base):

    __table__ = Table(
        "notification_deliveries",
        Base.metadata,
        schema=Base.metadata.schema,
        autoload_with=engine
    )