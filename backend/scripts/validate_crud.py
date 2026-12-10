from uuid import uuid4

from sqlalchemy import select, text
from sqlalchemy.exc import DBAPIError

from app.models import User, Category, Task
from app.db.session import SessionLocal


def require(condition, message):

    if not condition:
        raise RuntimeError(message)


def validate_crud():

    print("=" * 65)
    print("BOSLA - ORM CRUD VALIDATION")
    print("=" * 65)

    user_id = None
    category_id = None
    task_id = None

    test_email = f"crud.test.{uuid4().hex}@example.com"

    test_passed = False

    with SessionLocal() as db:

        try:

            # DATABASE ROLE VALIDATION

            database_role = db.scalar(
                text("SELECT current_user")
            )

            require(
                database_role == "bosla_backend",
                "Unexpected database role"
            )

            print("[PASS] DATABASE ROLE")


            # CREATE TEST USER

            user = User(
                email=test_email
            )

            db.add(user)
            db.flush()
            db.refresh(user)

            user_id = user.id

            require(
                user_id is not None,
                "User creation failed"
            )

            print("[PASS] CREATE USER")


            # CREATE CATEGORY

            category = Category(
                user_id=user_id,
                name=f"ORM_Test_{uuid4().hex}",
                description="Temporary validation record"
            )

            db.add(category)
            db.flush()
            db.refresh(category)

            category_id = category.id

            require(
                category_id is not None,
                "Category creation failed"
            )

            print("[PASS] CREATE CATEGORY")


            # SERVER DEFAULTS

            require(
                category.color == "#64748B",
                "Incorrect default color"
            )

            require(
                category.is_archived is False,
                "Incorrect archive default"
            )

            require(
                category.created_at is not None,
                "Missing created_at"
            )

            require(
                category.updated_at is not None,
                "Missing updated_at"
            )

            print("[PASS] SERVER DEFAULTS")


            # READ CATEGORY

            db.expire_all()

            saved_category = db.scalar(
                select(Category).where(
                    Category.id == category_id,
                    Category.user_id == user_id
                )
            )

            require(
                saved_category is not None,
                "Category read failed"
            )

            require(
                saved_category.description
                == "Temporary validation record",
                "Incorrect category description"
            )

            print("[PASS] READ CATEGORY")


            # UPDATE CATEGORY

            saved_category.description = (
                "Updated test record"
            )

            db.flush()
            db.refresh(saved_category)

            require(
                saved_category.description
                == "Updated test record",
                "Category update failed"
            )

            print("[PASS] UPDATE CATEGORY")


            # RESTRICTED DELETE

            try:

                with db.begin_nested():

                    db.delete(saved_category)
                    db.flush()

            except DBAPIError as error:

                sqlstate = getattr(
                    error.orig,
                    "sqlstate",
                    None
                )

                require(
                    sqlstate == "42501",
                    f"Unexpected database error: {sqlstate}"
                )

                print("[PASS] RESTRICTED DELETE")

            else:

                raise RuntimeError(
                    "Unauthorized category deletion succeeded"
                )


            # VERIFY RESTRICTED RECORD

            db.expire_all()

            protected_category = db.scalar(
                select(Category).where(
                    Category.id == category_id
                )
            )

            require(
                protected_category is not None,
                "Protected category is missing"
            )

            print("[PASS] PROTECTED RECORD VERIFICATION")


            # CREATE TASK

            task = Task(
                user_id=user_id,
                title=f"CRUD_Test_{uuid4().hex}"
            )

            db.add(task)
            db.flush()
            db.refresh(task)

            task_id = task.id

            require(
                task_id is not None,
                "Task creation failed"
            )

            print("[PASS] CREATE TASK")


            # ALLOWED DELETE

            db.delete(task)
            db.flush()

            deleted_task = db.scalar(
                select(Task).where(
                    Task.id == task_id
                )
            )

            require(
                deleted_task is None,
                "Task deletion failed"
            )

            print("[PASS] ALLOWED DELETE")

            test_passed = True

        except Exception as error:

            print(
                f"[FAIL] {type(error).__name__}: {error}"
            )

        finally:

            db.rollback()

            print("[DONE] TRANSACTION ROLLED BACK")


    # CLEANUP VERIFICATION

    try:

        with SessionLocal() as db:

            remaining_user = db.scalar(
                select(User.id).where(
                    User.email == test_email
                )
            )

            require(
                remaining_user is None,
                "Test user still exists"
            )

            if category_id is not None:

                remaining_category = db.scalar(
                    select(Category.id).where(
                        Category.id == category_id
                    )
                )

                require(
                    remaining_category is None,
                    "Test category still exists"
                )

            if task_id is not None:

                remaining_task = db.scalar(
                    select(Task.id).where(
                        Task.id == task_id
                    )
                )

                require(
                    remaining_task is None,
                    "Test task still exists"
                )

        print("[PASS] CLEANUP VERIFICATION")

    except Exception as error:

        print(f"[FAIL] CLEANUP: {error}")

        test_passed = False

    print("=" * 65)

    if test_passed:

        print("ORM CRUD VALIDATION SUCCESSFUL")

    else:

        print("ORM CRUD VALIDATION FAILED")

    print("=" * 65)

    return test_passed


if __name__ == "__main__":

    raise SystemExit(
        0 if validate_crud() else 1
    )