from datetime import datetime, timezone
from uuid import UUID

from sqlalchemy import select, func
from sqlalchemy.orm import Session

from app.models import User


class UserRepository:

    def __init__(self, db: Session):

        self.db = db

    def get_by_id(self, user_id: UUID) -> User | None:

        statement = select(User).where(
            User.id == user_id,
            User.deleted_at.is_(None)
        )

        return self.db.scalar(statement)

    def get_by_email(self, email: str) -> User | None:

        normalized_email = email.strip().lower()

        statement = select(User).where(
            func.lower(User.email) == normalized_email,
            User.deleted_at.is_(None)
        )

        return self.db.execute(
            statement
        ).scalar_one_or_none()

    def create(
        self,
        email: str,
        password_hash: str
    ) -> User:

        user = User(
            email=email.strip().lower(),
            password_hash=password_hash,
            status="pending"
        )

        self.db.add(user)
        self.db.flush()
        self.db.refresh(user)

        return user

    def update_last_login(self, user: User) -> User:

        user.last_login_at = datetime.now(timezone.utc)

        self.db.flush()
        self.db.refresh(user)

        return user