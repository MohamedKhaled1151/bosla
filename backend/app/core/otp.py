"""Secure OTP generation and verification."""

import hashlib
import hmac
import secrets
import re
from uuid import UUID


OTP_LENGTH = 6
OTP_EXPIRATION_MINUTES = 10
OTP_MAX_ATTEMPTS = 5

ALLOWED_PURPOSES = {
    "email_verification",
    "password_reset",
}


def generate_otp() -> str:
    """Generate a cryptographically secure OTP."""

    return f"{secrets.randbelow(10 ** OTP_LENGTH):06d}"


def hash_otp(
    otp: str,
    challenge_id: UUID,
    purpose: str,
    secret_key: str,
) -> str:
    """Protect an OTP using HMAC-SHA256."""

    if not re.fullmatch(r"[0-9]{6}", otp):
        raise ValueError("Invalid OTP format.")

    if purpose not in ALLOWED_PURPOSES:
        raise ValueError("Invalid OTP purpose.")

    if len(secret_key.encode("utf-8")) < 32:
        raise ValueError("OTP secret key is too short.")

    message = f"{challenge_id}:{purpose}:{otp}"

    return hmac.new(
        secret_key.encode("utf-8"),
        message.encode("utf-8"),
        hashlib.sha256,
    ).hexdigest()


def verify_otp(
    otp: str,
    challenge_id: UUID,
    purpose: str,
    secret_key: str,
    stored_hash: str,
) -> bool:
    """Compare the submitted OTP with its stored hash."""

    if not re.fullmatch(r"[0-9]{6}", otp):
        return False

    calculated_hash = hash_otp(
        otp=otp,
        challenge_id=challenge_id,
        purpose=purpose,
        secret_key=secret_key,
    )

    return hmac.compare_digest(
        calculated_hash,
        stored_hash,
    )
