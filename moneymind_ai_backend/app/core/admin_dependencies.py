from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from jwt import InvalidTokenError, decode

from fastapi import Request, HTTPException, status
from jwt import InvalidTokenError, decode

from app.core.config import (
    ADMIN_EMAIL,
    ADMIN_JWT_SECRET_KEY,
)

admin_oauth2_scheme = OAuth2PasswordBearer(
    tokenUrl="/admin/login"
)


def get_current_admin(request: Request) -> str:

    token = request.cookies.get("admin_access_token")

    credentials_error = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Admin login required.",
    )

    if not token:
        raise credentials_error

    try:
        payload = decode(
            token,
            ADMIN_JWT_SECRET_KEY,
            algorithms=["HS256"],
        )

        email = payload.get("sub")
        role = payload.get("role")

        if email != ADMIN_EMAIL or role != "admin":
            raise credentials_error

    except InvalidTokenError:
        raise credentials_error

    return email
