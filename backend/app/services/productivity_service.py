from datetime import datetime, timezone

from fastapi import HTTPException

from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.repositories.productivity_repository import (
    ProductivityRepository,
)


class ProductivityService:

    def __init__(self, db: Session):

        self.db = db
        self.repository = ProductivityRepository(db)

    def list_all(
        self, table, user_id,
        limit=100, offset=0
    ):

        return self.repository.list_all(
            table, user_id, limit, offset
        )

    def get(self, table, user_id, entity_id):

        result = self.repository.get(
            table, user_id, entity_id
        )

        if result is None:
            raise HTTPException(
                status_code=404,
                detail="Resource not found",
            )

        return result

    def create(self, table, user_id, request):

        try:

            result = self.repository.create(
                table,
                user_id,
                request.model_dump(),
            )

            self.db.commit()

            return result

        except IntegrityError:

            self.db.rollback()

            raise HTTPException(
                status_code=409,
                detail="Invalid or conflicting data",
            )

        except Exception:

            self.db.rollback()
            raise

    def update(
        self, table, user_id,
        entity_id, request
    ):

        try:

            data = request.model_dump(
                exclude_unset=True
            )

            for field in ("name", "title"):
                if field in data and not data[field]:
                    raise HTTPException(
                        status_code=422,
                        detail=f"{field} cannot be empty",
                    )

            if table in {"goals", "tasks"}:

                if "status" in data:

                    current = self.get(
                        table, user_id, entity_id
                    )

                    if data["status"] == "completed":

                        data["completed_at"] = (
                            current["completed_at"]
                            or datetime.now(timezone.utc)
                        )

                    else:

                        data["completed_at"] = None

            result = self.repository.update(
                table, user_id, entity_id, data
            )

            if result is None:
                raise HTTPException(
                    status_code=404,
                    detail="Resource not found",
                )

            self.db.commit()

            return result

        except IntegrityError:

            self.db.rollback()

            raise HTTPException(
                status_code=409,
                detail="Invalid or conflicting data",
            )

        except Exception:

            self.db.rollback()
            raise

    def delete(self, table, user_id, entity_id):

        try:

            if table in {"categories", "activities"}:

                result = self.repository.update(
                    table,
                    user_id,
                    entity_id,
                    {"is_archived": True},
                )

            else:

                result = self.repository.delete(
                    table, user_id, entity_id
                )

            if result is None:
                raise HTTPException(
                    status_code=404,
                    detail="Resource not found",
                )

            self.db.commit()

            return {
                "message": (
                    "Resource archived"
                    if table in {"categories", "activities"}
                    else "Resource deleted"
                )
            }

        except IntegrityError:

            self.db.rollback()

            raise HTTPException(
                status_code=409,
                detail="Resource has related records",
            )

        except Exception:

            self.db.rollback()
            raise