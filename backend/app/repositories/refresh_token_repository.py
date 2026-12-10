from datetime import datetime, timezone
from uuid import UUID

from sqlalchemy import select, update, text
from sqlalchemy.orm import Session

from app.models import RefreshToken


class RefreshTokenRepository:

    def __init__(self, db: Session):
        self.db = db

    # Session Locking

    def lock_family(self, family_id: UUID) -> None:

        statement = text(
            """
            SELECT pg_advisory_xact_lock(
                hashtextextended(:family_id, 0)
            )
            """
        )

        self.db.execute(
            statement,
            {"family_id": str(family_id)}
        )

    # Create Refresh Token

    def create(
        self,
        token_id: UUID,
        user_id: UUID,
        family_id: UUID,
        token_hash: str,
        expires_at: datetime
    ) -> RefreshToken:

        refresh_token = RefreshToken(
            id=token_id,
            user_id=user_id,
            family_id=family_id,
            token_hash=token_hash,
            expires_at=expires_at
        )

        self.db.add(refresh_token)
        self.db.flush()

        return refresh_token

    # Find Refresh Token

    def get_by_hash(
        self,
        token_hash: str,
        for_update: bool = False
    ) -> RefreshToken | None:

        statement = select(RefreshToken).where(
            RefreshToken.token_hash == token_hash
        ).execution_options(populate_existing=True)

        if for_update:
            statement = statement.with_for_update()

        return self.db.scalar(statement)

    # Revoke Refresh Token

    def revoke(
        self,
        refresh_token: RefreshToken,
        replaced_by: UUID | None = None
    ) -> None:

        refresh_token.revoked_at = datetime.now(
            timezone.utc
        )

        refresh_token.replaced_by = replaced_by

        self.db.flush()

    # Revoke Token Family

    def revoke_family(
        self,
        family_id: UUID
    ) -> None:

        statement = (
            update(RefreshToken)
            .where(
                RefreshToken.family_id == family_id,
                RefreshToken.revoked_at.is_(None)
            )
            .values(
                revoked_at=datetime.now(timezone.utc)
            )
        )

        self.db.execute(statement)
        self.db.flush()