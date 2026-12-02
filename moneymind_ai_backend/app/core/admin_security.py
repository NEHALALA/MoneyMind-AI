from datetime import datetime, timedelta, timezone

import jwt

from app.core.config import (
    ADMIN_EMAIL,
    ADMIN_PASSWORD_HASH,
    ADMIN_JWT_SECRET_KEY,
    ADMIN_ACCESS_TOKEN_EXPIRE_MINUTES,
)
from app.core.security import verify_password


def verify_admin_credentials(email: str, password: str) -> bool:
    print("Email received:", repr(email))
    print("Configured email:", repr(ADMIN_EMAIL))

    email_matches = email.strip().lower() == ADMIN_EMAIL.strip().lower()
    print("Email matches:", email_matches)

    password_matches = verify_password(password, ADMIN_PASSWORD_HASH)
    print("Password matches:", password_matches)

    return email_matches and password_matches


def create_admin_access_token() -> str:
    expires_at = datetime.now(timezone.utc) + timedelta(
        minutes=ADMIN_ACCESS_TOKEN_EXPIRE_MINUTES
    )

    payload = {
        "sub": ADMIN_EMAIL,
        "role": "admin",
        "exp": expires_at,
    }

    return jwt.encode(
        payload,
        ADMIN_JWT_SECRET_KEY,
        algorithm="HS256",
    )