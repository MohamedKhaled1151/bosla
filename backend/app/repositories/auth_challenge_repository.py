"""Database operations for authentication challenges."""

from datetime import datetime
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.orm import Session


class AuthChallengeRepository:

    def __init__(self, db: Session):

        self.db = db

    def lock_user(self, user_id: UUID):

        result = self.db.execute(
            text("""
                SELECT id
                FROM public.users
                WHERE id = :user_id
                FOR UPDATE
            """),
            {"user_id": user_id},
        )

        return result.scalar_one_or_none()

    def revoke_open_challenges(
        self,
        user_id: UUID,
        purpose: str,
    ) -> int:

        result = self.db.execute(
            text("""
                UPDATE public.auth_challenges

                SET revoked_at = clock_timestamp()

                WHERE user_id = :user_id
                  AND purpose = :purpose
                  AND consumed_at IS NULL
                  AND revoked_at IS NULL
            """),
            {
                "user_id": user_id,
                "purpose": purpose,
            },
        )

        return result.rowcount

    def create(
        self,
        challenge_id: UUID,
        user_id: UUID,
        purpose: str,
        secret_hash: str,
        expires_at: datetime,
        max_attempts: int = 5,
    ):

        result = self.db.execute(
            text("""
                INSERT INTO public.auth_challenges (
                    id,
                    user_id,
                    purpose,
                    secret_hash,
                    expires_at,
                    max_attempts
                )
                VALUES (
                    :challenge_id,
                    :user_id,
                    :purpose,
                    :secret_hash,
                    :expires_at,
                    :max_attempts
                )
                RETURNING *
            """),
            {
                "challenge_id": challenge_id,
                "user_id": user_id,
                "purpose": purpose,
                "secret_hash": secret_hash,
                "expires_at": expires_at,
                "max_attempts": max_attempts,
            },
        )

        return result.mappings().one()

    def get_open_challenge(
        self,
        user_id: UUID,
        purpose: str,
    ):

        result = self.db.execute(
            text("""
                SELECT *

                FROM public.auth_challenges

                WHERE user_id = :user_id
                  AND purpose = :purpose
                  AND consumed_at IS NULL
                  AND revoked_at IS NULL

                FOR UPDATE
            """),
            {
                "user_id": user_id,
                "purpose": purpose,
            },
        )

        return result.mappings().one_or_none()

    def increment_failed_attempts(
        self,
        challenge_id: UUID,
    ):

        result = self.db.execute(
            text("""
                UPDATE public.auth_challenges

                SET
                    failed_attempts = failed_attempts + 1,

                    revoked_at = CASE
                        WHEN failed_attempts + 1 >= max_attempts
                        THEN clock_timestamp()
                        ELSE revoked_at
                    END

                WHERE id = :challenge_id
                  AND consumed_at IS NULL
                  AND revoked_at IS NULL
                  AND expires_at > clock_timestamp()
                  AND failed_attempts < max_attempts

                RETURNING failed_attempts, revoked_at
            """),
            {"challenge_id": challenge_id},
        )

        return result.mappings().one_or_none()

    def consume(
        self,
        challenge_id: UUID,
    ) -> bool:

        result = self.db.execute(
            text("""
                WITH attempt_time AS (
                    SELECT clock_timestamp() AS verified_at
                )

                UPDATE public.auth_challenges AS challenge

                SET consumed_at = attempt_time.verified_at

                FROM attempt_time

                WHERE challenge.id = :challenge_id
                  AND challenge.consumed_at IS NULL
                  AND challenge.revoked_at IS NULL
                  AND challenge.expires_at > attempt_time.verified_at
                  AND challenge.failed_attempts < challenge.max_attempts

                RETURNING challenge.id
            """),
            {"challenge_id": challenge_id},
        )

        return result.scalar_one_or_none() is not None
