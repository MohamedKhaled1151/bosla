from pathlib import Path
import difflib
import hashlib
import re


BASE_DIR = Path(__file__).resolve().parent.parent

VERIFICATION_DIR = (
    BASE_DIR / "migrations" / "verification"
)

ORIGINAL_FILE = VERIFICATION_DIR / "original_schema.sql"

TEST_FILE = VERIFICATION_DIR / "test_schema.sql"

DIFF_FILE = VERIFICATION_DIR / "schema_diff.txt"


def normalize_schema(file_path):

    content = file_path.read_text(
        encoding="utf-8-sig"
    )

    content = re.sub(
        r"^\\(?:un)?restrict[ \t]+[A-Za-z0-9]+[ \t]*$",
        "",
        content,
        flags=re.MULTILINE,
    )

    return content.strip()


def calculate_hash(content):

    return hashlib.sha256(
        content.encode("utf-8")
    ).hexdigest()


def main():

    original = normalize_schema(ORIGINAL_FILE)

    reconstructed = normalize_schema(TEST_FILE)

    print("=" * 60)
    print("BOSLA MIGRATION SCHEMA COMPARISON")
    print("=" * 60)

    print(
        "Original SHA256:",
        calculate_hash(original),
    )

    print(
        "Test SHA256:",
        calculate_hash(reconstructed),
    )

    if original == reconstructed:

        DIFF_FILE.write_text(
            "",
            encoding="utf-8",
        )

        print("[PASS] Schema definitions match.")
        print("[PASS] No schema differences found.")

    else:

        differences = list(
            difflib.unified_diff(
                original.splitlines(),
                reconstructed.splitlines(),
                fromfile="original_schema.sql",
                tofile="test_schema.sql",
                lineterm="",
            )
        )

        DIFF_FILE.write_text(
            "\n".join(differences),
            encoding="utf-8",
        )

        print("[REVIEW] Schema differences detected.")
        print(f"Diff lines: {len(differences)}")
        print(f"Report: {DIFF_FILE}")

        raise SystemExit(1)

    print("=" * 60)


if __name__ == "__main__":
    main()