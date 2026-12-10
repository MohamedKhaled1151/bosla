from sqlalchemy import (
    MetaData,
    Table,
    select,
    insert,
    update,
    delete,
)

from sqlalchemy.orm import Session


class ProductivityRepository:

    ALLOWED_TABLES = {
        "categories",
        "activities",
        "goals",
        "tasks",
    }

    def __init__(self, db: Session):

        self.db = db
        self.metadata = MetaData()

    def table(self, table_name):

        if table_name not in self.ALLOWED_TABLES:
            raise ValueError("Invalid table")

        return Table(
            table_name,
            self.metadata,
            schema="public",
            autoload_with=self.db.connection(),
        )

    def list_all(
        self, table_name, user_id,
        limit=100, offset=0
    ):

        table = self.table(table_name)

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

        return self.db.execute(
            statement
        ).mappings().all()

    def get(self, table_name, user_id, entity_id):

        table = self.table(table_name)

        statement = select(table).where(
            table.c.id == entity_id,
            table.c.user_id == user_id,
        )

        return self.db.execute(
            statement
        ).mappings().first()

    def create(self, table_name, user_id, data):

        table = self.table(table_name)

        statement = (
            insert(table)
            .values(user_id=user_id, **data)
            .returning(*table.c)
        )

        return self.db.execute(
            statement
        ).mappings().one()

    def update(
        self, table_name, user_id,
        entity_id, data
    ):

        table = self.table(table_name)

        if not data:
            return self.get(
                table_name, user_id, entity_id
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

        return self.db.execute(
            statement
        ).mappings().first()

    def delete(
        self, table_name, user_id, entity_id
    ):

        table = self.table(table_name)

        statement = (
            delete(table)
            .where(
                table.c.id == entity_id,
                table.c.user_id == user_id,
            )
            .returning(table.c.id)
        )

        return self.db.execute(
            statement
        ).scalar_one_or_none()