
import os

from dotenv import load_dotenv

load_dotenv()

JWT_SECRET_KEY = os.getenv("JWT_SECRET_KEY")
JWT_ALGORITHM = os.getenv("JWT_ALGORITHM", "HS256")
ACCESS_TOKEN_EXPIRE_MINUTES = int(
    os.getenv("ACCESS_TOKEN_EXPIRE_MINUTES", "30")
)

if not JWT_SECRET_KEY or JWT_SECRET_KEY == "replace_this_with_a_random_secret":
    raise RuntimeError(
        "JWT_SECRET_KEY is missing or insecure. Configure it in your .env file."
    )

ADMIN_EMAIL = os.getenv("ADMIN_EMAIL")
ADMIN_PASSWORD_HASH = os.getenv("ADMIN_PASSWORD_HASH")
ADMIN_JWT_SECRET_KEY = os.getenv("ADMIN_JWT_SECRET_KEY")
ADMIN_ACCESS_TOKEN_EXPIRE_MINUTES = int(
    os.getenv("ADMIN_ACCESS_TOKEN_EXPIRE_MINUTES", "60")
)

if not ADMIN_EMAIL or not ADMIN_PASSWORD_HASH or not ADMIN_JWT_SECRET_KEY:
    raise RuntimeError(
        "Admin configuration is missing. Check ADMIN_EMAIL, "
        "ADMIN_PASSWORD_HASH, and ADMIN_JWT_SECRET_KEY in .env."
    )