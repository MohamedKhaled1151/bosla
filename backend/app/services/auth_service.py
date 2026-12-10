from datetime import datetime, timezone
from uuid import UUID, uuid4

import jwt

from app.core.account_policy import can_access_account

from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.security import (
    hash_password,
    verify_password,
    create_access_token,
    create_refresh_token,
    decode_token,
    hash_token
)

from app.repositories.user_repository import UserRepository

from app.repositories.refresh_token_repository import (
    RefreshTokenRepository
)

from app.schemas.auth import (
    RegisterRequest,
    LoginRequest,
    UserResponse,
    TokenResponse
)


class EmailAlreadyExistsError(Exception):
    pass


class InvalidCredentialsError(Exception):
    pass


class InvalidRefreshTokenError(Exception):
    pass


class RefreshTokenReuseError(InvalidRefreshTokenError):
    pass


DUMMY_PASSWORD_HASH = hash_password(uuid4().hex)


class AuthService:

    def __init__(self, db: Session):

        self.db = db
        self.user_repository = UserRepository(db)
        self.refresh_token_repository = RefreshTokenRepository(db)

    def _lock_account(self, user_id: UUID):

        return self.db.execute(
            text('''
                SELECT id
                FROM public.users
                WHERE id = :id
                FOR UPDATE
            '''),
            {"id": user_id},
        ).scalar_one_or_none()

    # Token Issuing

    def _issue_tokens(
        self,
        user_id: UUID,
        family_id: UUID | None = None
    ) -> TokenResponse:

        if family_id is None:
            family_id = uuid4()

        session_version = self.db.execute(
            text("""
                SELECT session_version
                FROM public.users
                WHERE id = :id
            """),
            {"id": user_id},
        ).scalar_one()

        access_token = create_access_token(
            str(user_id),
            session_version,
        )

        refresh_token = create_refresh_token(
            str(user_id),
            session_version,
        )

        payload = decode_token(refresh_token, "refresh")

        self.refresh_token_repository.create(
            token_id=UUID(payload["jti"]),
            user_id=user_id,
            family_id=family_id,
            token_hash=hash_token(refresh_token),
            expires_at=datetime.fromtimestamp(
                payload["exp"],
                tz=timezone.utc
            )
        )

        return TokenResponse(
            access_token=access_token,
            refresh_token=refresh_token
        )

    # Refresh Token Validation

    def _validate_refresh_token(
        self,
        token: str
    ) -> dict:

        try:

            payload = decode_token(token, "refresh")

            UUID(payload["sub"])
            UUID(payload["jti"])

            return payload

        except (
            jwt.InvalidTokenError,
            ValueError,
            TypeError,
            KeyError,
            AttributeError
        ):

            raise InvalidRefreshTokenError(
                "Invalid or expired refresh token"
            ) from None

    # Registration

    def register(
        self,
        data: RegisterRequest
    ) -> UserResponse:

        try:

            existing_user = self.user_repository.get_by_email(
                data.email
            )

            if existing_user is not None:

                raise EmailAlreadyExistsError(
                    "Email already registered"
                )

            hashed_password = hash_password(
                data.password
            )

            user = self.user_repository.create(
                email=data.email,
                password_hash=hashed_password
            )

            response = UserResponse.model_validate(user)

            self.db.commit()

            return response

        except IntegrityError as error:

            self.db.rollback()

            constraint_name = getattr(
                getattr(error.orig, "diag", None),
                "constraint_name",
                None
            )

            if constraint_name == "users_email_unique":

                raise EmailAlreadyExistsError(
                    "Email already registered"
                ) from None

            raise

        except Exception:

            self.db.rollback()
            raise

    # Login

    def login(
        self,
        data: LoginRequest
    ) -> TokenResponse:

        try:

            user = self.user_repository.get_by_email(
                data.email
            )

            if user is not None:
                self._lock_account(user.id)
                self.db.refresh(user)

            stored_hash = (
                user.password_hash
                if user is not None and user.password_hash
                else DUMMY_PASSWORD_HASH
            )

            password_valid = verify_password(
                data.password,
                stored_hash
            )

            if (
                user is None
                or not user.password_hash
                or not password_valid
                or not can_access_account(
                    status=user.status,
                    email_verified_at=user.email_verified_at,
                    deleted_at=user.deleted_at,
                )
            ):

                raise InvalidCredentialsError(
                    "Invalid email or password"
                )

            self.user_repository.update_last_login(user)

            response = self._issue_tokens(
                user_id=user.id
            )

            self.db.commit()

            return response

        except Exception:

            self.db.rollback()
            raise

    # Refresh Token Rotation

    def refresh(
        self,
        refresh_token: str
    ) -> TokenResponse:

        try:

            payload = self._validate_refresh_token(
                refresh_token
            )

            user_id = UUID(payload["sub"])

            if self._lock_account(user_id) is None:
                raise InvalidRefreshTokenError(
                    "Invalid user session"
                )

            token_id = UUID(payload["jti"])

            token_hash = hash_token(refresh_token)

            stored_token = (
                self.refresh_token_repository.get_by_hash(
                    token_hash
                )
            )

            if stored_token is None:

                raise InvalidRefreshTokenError(
                    "Invalid refresh token"
                )

            family_id = stored_token.family_id

            self.refresh_token_repository.lock_family(
                family_id
            )

            stored_token = (
                self.refresh_token_repository.get_by_hash(
                    token_hash,
                    for_update=True
                )
            )

            if (
                stored_token is None
                or stored_token.id != token_id
                or stored_token.user_id != user_id
                or stored_token.family_id != family_id
            ):

                raise InvalidRefreshTokenError(
                    "Invalid refresh token"
                )

            if stored_token.revoked_at is not None:

                self.refresh_token_repository.revoke_family(
                    family_id
                )

                self.db.commit()

                raise RefreshTokenReuseError(
                    "Refresh token reuse detected"
                )

            if stored_token.expires_at <= datetime.now(
                timezone.utc
            ):

                raise InvalidRefreshTokenError(
                    "Refresh token expired"
                )

            user = self.user_repository.get_by_id(
                user_id
            )

            if (
                user is None
                or not can_access_account(
                    status=user.status,
                    email_verified_at=user.email_verified_at,
                    deleted_at=user.deleted_at,
                )
            ):

                raise InvalidRefreshTokenError(
                    "Invalid user session"
                )

            if payload["sv"] != user.session_version:

                raise InvalidRefreshTokenError(
                    "Invalid session version"
                )

            response = self._issue_tokens(
                user_id=user_id,
                family_id=family_id
            )

            new_payload = decode_token(
                response.refresh_token,
                "refresh"
            )

            new_token_id = UUID(new_payload["jti"])

            self.refresh_token_repository.revoke(
                stored_token,
                replaced_by=new_token_id
            )

            self.db.commit()

            return response

        except Exception:

            self.db.rollback()
            raise