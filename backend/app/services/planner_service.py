from contextlib import contextmanager

from fastapi import HTTPException

from sqlalchemy import (
    MetaData,
    Table,
    select,
    insert,
    update,
    delete,
)

from sqlalchemy.exc import DBAPIError
from sqlalchemy.orm import Session


class PlannerService:

    ALLOWED_TABLES = {
        "plans",
        "plan_items",
        "user_routines",
    }

    def __init__(self, db: Session):

        self.db = db
        self.metadata = MetaData()

    def table(self, name):

        if name not in self.ALLOWED_TABLES:
            raise ValueError("Invalid table")

        return Table(
            name,
            self.metadata,
            schema="public",
            autoload_with=self.db.connection(),
        )

    @contextmanager
    def transaction(self):

        try:

            yield
            self.db.commit()

        except DBAPIError as error:

            self.db.rollback()

            code = getattr(
                error.orig, "sqlstate", None
            )

            if code in {
                "23502",
                "23503",
                "23505",
                "23514",
                "23P01",
                "P0001",
                "40P01",
                "40001",
            }:
                raise HTTPException(
                    status_code=409,
                    detail="Invalid or conflicting planning data",
                ) from error

            raise

        except Exception:

            self.db.rollback()
            raise

    def list_all(
        self, name, user_id,
        limit=100, offset=0
    ):

        table = self.table(name)

        statement = (
            select(table)
            .where(table.c.user_id == user_id)
            .order_by(
                table.c.created_at.desc(),
                table.c.id,
            )
            .limit(limit)
            .offset(offset)
        )

        rows = self.db.execute(
            statement
        ).mappings().all()

        return [dict(row) for row in rows]

    def get(self, name, user_id, entity_id):

        table = self.table(name)

        statement = select(table).where(
            table.c.id == entity_id,
            table.c.user_id == user_id,
        )

        result = self.db.execute(
            statement
        ).mappings().first()

        if result is None:

            raise HTTPException(
                status_code=404,
                detail="Resource not found",
            )

        return dict(result)

    def create(self, name, user_id, request):

        with self.transaction():

            table = self.table(name)

            data = request.model_dump()

            if name == "plans":
                data["source"] = "manual"

            if name == "user_routines":

                for field in ("start_time", "end_time"):

                    if data[field].tzinfo is not None:
                        raise HTTPException(
                            status_code=422,
                            detail="Routine time must be local time",
                        )

            statement = (
                insert(table)
                .values(
                    user_id=user_id,
                    **data,
                )
                .returning(*table.c)
            )

            return dict(
                self.db.execute(
                    statement
                ).mappings().one()
            )

    def update(
        self, name, user_id,
        entity_id, request
    ):

        with self.transaction():

            table = self.table(name)

            data = request.model_dump(
                exclude_unset=True
            )

            for field, value in data.items():

                if (
                    value is None
                    and not table.c[field].nullable
                ):
                    raise HTTPException(
                        status_code=422,
                        detail=f"{field} cannot be null",
                    )

            if "title" in data and not data["title"]:

                raise HTTPException(
                    status_code=422,
                    detail="Title cannot be empty",
                )

            if name == "user_routines":

                for field in ("start_time", "end_time"):

                    if (
                        field in data
                        and data[field].tzinfo is not None
                    ):
                        raise HTTPException(
                            status_code=422,
                            detail="Routine time must be local time",
                        )

            if not data:

                return self.get(
                    name, user_id, entity_id
                )

            statement = (
                update(table)
                .where(
                    table.c.id == entity_id,
                    table.c.user_id == user_id,
                )
                .values(**data)
                .returning(*table.c)
            )

            result = self.db.execute(
                statement
            ).mappings().first()

            if result is None:

                raise HTTPException(
                    status_code=404,
                    detail="Resource not found",
                )

            return dict(result)

    def delete(self, name, user_id, entity_id):

        with self.transaction():

            table = self.table(name)

            if name == "plans":

                statement = (
                    update(table)
                    .where(
                        table.c.id == entity_id,
                        table.c.user_id == user_id,
                    )
                    .values(status="cancelled")
                    .returning(table.c.id)
                )

                message = "Plan cancelled"

            elif name == "user_routines":

                statement = (
                    update(table)
                    .where(
                        table.c.id == entity_id,
                        table.c.user_id == user_id,
                    )
                    .values(is_active=False)
                    .returning(table.c.id)
                )

                message = "Routine deactivated"

            else:

                statement = (
                    delete(table)
                    .where(
                        table.c.id == entity_id,
                        table.c.user_id == user_id,
                    )
                    .returning(table.c.id)
                )

                message = "Plan item deleted"

            result = self.db.execute(
                statement
            ).scalar_one_or_none()

            if result is None:

                raise HTTPException(
                    status_code=404,
                    detail="Resource not found",
                )

            return {"message": message}

    def plan_timeline(self, user_id, plan_id):

        self.get("plans", user_id, plan_id)

        table = self.table("plan_items")

        statement = (
            select(table)
            .where(
                table.c.user_id == user_id,
                table.c.plan_id == plan_id,
            )
            .order_by(
                table.c.scheduled_start,
                table.c.id,
            )
        )

        rows = self.db.execute(
            statement
        ).mappings().all()

        return [dict(row) for row in rows]

    def calendar(self, user_id, start, end):

        if end <= start:

            raise HTTPException(
                status_code=422,
                detail="End must be after start",
            )

        table = self.table("plan_items")
        plans = self.table("plans")

        statement = (
            select(table)
            .join(
                plans,
                (
                    table.c.plan_id == plans.c.id
                ) & (
                    table.c.user_id == plans.c.user_id
                ),
            )
            .where(
                table.c.user_id == user_id,
                table.c.scheduled_start < end,
                table.c.scheduled_end > start,
                table.c.status != "cancelled",
                plans.c.status != "cancelled",
            )
            .order_by(
                table.c.scheduled_start,
                table.c.id,
            )
        )

        rows = self.db.execute(
            statement
        ).mappings().all()

        return [dict(row) for row in rows]