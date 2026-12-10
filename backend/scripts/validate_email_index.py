from sqlalchemy import text

from app.db.session import engine
from app.core.config import settings


def validate_email_index():

    print("=" * 70)
    print("BOSLA - EMAIL UNIQUE INDEX VALIDATION")
    print("=" * 70)

    query = text("""
        SELECT
            i.relname AS index_name,
            ix.indisunique AS is_unique,
            ix.indisvalid AS is_valid,
            ix.indisready AS is_ready,
            pg_get_indexdef(ix.indexrelid) AS definition
        FROM pg_index ix
        JOIN pg_class t
            ON t.oid = ix.indrelid
        JOIN pg_class i
            ON i.oid = ix.indexrelid
        JOIN pg_namespace n
            ON n.oid = t.relnamespace
        WHERE n.nspname = :schema
          AND t.relname = 'users'
        ORDER BY i.relname
    """)

    with engine.connect() as connection:

        indexes = connection.execute(
            query,
            {"schema": settings.DB_SCHEMA}
        ).mappings().all()

    email_indexes = []

    for index in indexes:

        print(f"\nIndex: {index['index_name']}")
        print(f"Unique: {index['is_unique']}")
        print(f"Valid: {index['is_valid']}")
        print(f"Ready: {index['is_ready']}")
        print(f"Definition: {index['definition']}")

        if (
            index["is_unique"]
            and index["is_valid"]
            and index["is_ready"]
            and "email" in index["definition"].lower()
        ):
            email_indexes.append(index)

    print("\n" + "=" * 70)
    print("VALIDATION SUMMARY")
    print("=" * 70)

    print(f"Total User Indexes: {len(indexes)}")
    print(f"Candidate Email Unique Indexes: {len(email_indexes)}")

    if email_indexes:

        for index in email_indexes:
            print(f"Candidate: {index['index_name']}")
            print(f"Definition: {index['definition']}")

        print("EMAIL INDEX FOUND - REVIEW DEFINITION")

    else:
        print("EMAIL UNIQUE INDEX REQUIRES REVIEW")

    print("=" * 70)


if __name__ == "__main__":
    validate_email_index()