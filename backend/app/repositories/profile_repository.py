from sqlalchemy import MetaData, Table, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.orm import Session


class ProfileRepository:

    ALLOWED_TABLES = {
        "user_profiles",
        "user_preferences",
        "user_planning_preferences",
    }

    def __init__(self, db: Session):
        self.db = db
        self.metadata = MetaData()

    def get_table(self, table_name):

        if table_name not in self.ALLOWED_TABLES:
            raise ValueError("Invalid profile table")

        return Table(
            table_name,
            self.metadata,
            schema="public",
            autoload_with=self.db.connection(),
            extend_existing=True,
        )

    def get(self, table_name, user_id):

        table = self.get_table(table_name)

        statement = select(table).where(
            table.c.user_id == user_id
        )

        return self.db.execute(
            statement
        ).mappings().first()

    def upsert(self, table_name, user_id, data):

        table = self.get_table(table_name)

        statement = insert(table).values(
            user_id=user_id,
            **data,
        )

        if data:

            statement = statement.on_conflict_do_update(
                index_elements=[table.c.user_id],
                set_=data,
            )

        else:

            statement = statement.on_conflict_do_nothing(
                index_elements=[table.c.user_id],
            )

        self.db.execute(statement)

        return self.get(table_name, user_id)