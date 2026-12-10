from uuid import uuid4

from sqlalchemy import select
from sqlalchemy.exc import IntegrityError

from app.models import User, Category
from app.db.session import SessionLocal


def validate_transactions():

    print("=" * 65)
    print("BOSLA - TRANSACTION ROLLBACK VALIDATION")
    print("=" * 65)

    test_email = f"transaction.test.{uuid4().hex}@example.com"

    user_id = None
    category_id = None
    expected_error = False

    try:

        with SessionLocal() as db:

            with db.begin():

                # CREATE USER

                user = User(email=test_email)

                db.add(user)
                db.flush()

                user_id = user.id

                print("[PASS] CREATE USER")


                # CREATE CATEGORY

                category = Category(
                    user_id=user_id,
                    name=f"Transaction_Test_{uuid4().hex}"
                )

                db.add(category)
                db.flush()

                category_id = category.id

                print("[PASS] CREATE CATEGORY")


                # FORCE DATABASE FAILURE

                duplicate_user = User(
                    email=test_email
                )

                db.add(duplicate_user)

                db.flush()

    except IntegrityError as error:

        sqlstate = getattr(
            error.orig,
            "sqlstate",
            None
        )

        constraint_name = getattr(
            getattr(error.orig, "diag", None),
            "constraint_name",
            None
        )

        if (
            sqlstate != "23505"
            or constraint_name != "users_email_unique"
        ):

            print("[FAIL] Unexpected integrity error")
            return False

        expected_error = True

        print("[PASS] DUPLICATE EMAIL REJECTED")
        print("[PASS] TRANSACTION FAILURE DETECTED")

    except Exception as error:

        print(f"[FAIL] {type(error).__name__}: {error}")
        return False

    if not expected_error:

        print("[FAIL] Expected database error did not occur")
        return False

    if user_id is None or category_id is None:

        print("[FAIL] Initial records were not created")
        return False


    # VERIFY AUTOMATIC ROLLBACK

    with SessionLocal() as db:

        remaining_user = db.scalar(
            select(User.id).where(
                User.email == test_email
            )
        )

        remaining_category = db.scalar(
            select(Category.id).where(
                Category.id == category_id
            )
        )

        if remaining_user is not None:

            print("[FAIL] User rollback verification")
            return False

        print("[PASS] USER ROLLBACK VERIFICATION")

        if remaining_category is not None:

            print("[FAIL] Category rollback verification")
            return False

        print("[PASS] CATEGORY ROLLBACK VERIFICATION")

    print("[PASS] AUTOMATIC TRANSACTION ROLLBACK")

    print("=" * 65)
    print("TRANSACTION VALIDATION SUCCESSFUL")
    print("=" * 65)

    return True


if __name__ == "__main__":

    raise SystemExit(
        0 if validate_transactions() else 1
    )