
from fastapi import (
    APIRouter,
    Depends,
    HTTPException,
    Request,
    Response,
    status,
)
from fastapi.templating import Jinja2Templates
from pydantic import BaseModel
from sqlalchemy.orm import Session

from app.core.admin_security import (
    verify_admin_credentials,
    create_admin_access_token,
)
from app.core.admin_dependencies import get_current_admin
from app.core.config import ADMIN_ACCESS_TOKEN_EXPIRE_MINUTES
from app.database import get_db
from app.models.user import User
from app.models.transaction import Transaction

router = APIRouter(prefix="/admin", tags=["Admin"])

templates = Jinja2Templates(directory="app/templates")


class AdminLoginRequest(BaseModel):
    email: str
    password: str


@router.get("/login")
def admin_login_page(request: Request):
    return templates.TemplateResponse(
        request=request,
        name="admin/login.html",
        context={},
    )


@router.post("/login")
def admin_login(
    data: AdminLoginRequest,
    response: Response,
):
    is_valid = verify_admin_credentials(
        data.email,
        data.password,
    )

    if not is_valid:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid admin email or password.",
        )

    token = create_admin_access_token()

    response.set_cookie(
        key="admin_access_token",
        value=token,
        httponly=True,
        secure=False,  # Local development only; use True with HTTPS in production.
        samesite="lax",
        max_age=ADMIN_ACCESS_TOKEN_EXPIRE_MINUTES * 60,
        path="/admin",
    )

    return {
        "message": "Admin login successful",
    }


@router.get("/dashboard")
def admin_dashboard(
    request: Request,
    admin: str = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    total_users = db.query(User).count()

    total_transactions = db.query(Transaction).count()

    total_income = (
        db.query(Transaction.amount)
        .filter(Transaction.is_income.is_(True))
        .all()
    )

    total_expenses = (
        db.query(Transaction.amount)
        .filter(Transaction.is_income.is_(False))
        .all()
    )

    income_sum = sum(item[0] for item in total_income)
    expense_sum = sum(item[0] for item in total_expenses)

    users = (
        db.query(User)
        .order_by(User.created_at.desc())
        .all()
    )

    return templates.TemplateResponse(
        request=request,
        name="admin/dashboard.html",
        context={
            "admin": admin,
            "total_users": total_users,
            "total_transactions": total_transactions,
            "total_income": income_sum,
            "total_expenses": expense_sum,
            "users": users,
        },
    )


@router.get("/users/{user_id}")
def admin_user_details(
    user_id: str,
    request: Request,
    admin: str = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    user = db.query(User).filter(User.id == user_id).first()

    if user is None:
        raise HTTPException(
            status_code=404,
            detail="User not found.",
        )

    transactions = (
        db.query(Transaction)
        .filter(Transaction.user_id == user_id)
        .order_by(Transaction.date.desc())
        .all()
    )

    total_income = sum(
        transaction.amount
        for transaction in transactions
        if transaction.is_income
    )

    total_expenses = sum(
        transaction.amount
        for transaction in transactions
        if not transaction.is_income
    )

    return templates.TemplateResponse(
        request=request,
        name="admin/user_details.html",
        context={
            "admin": admin,
            "user": user,
            "transactions": transactions,
            "total_transactions": len(transactions),
            "total_income": total_income,
            "total_expenses": total_expenses,
            "net_balance": total_income - total_expenses,
        },
    )

@router.post("/logout")
def admin_logout(response: Response):
    response.delete_cookie(
        key="admin_access_token",
        path="/admin",
        httponly=True,
        secure=False,  # Local development only
        samesite="lax",
    )

    return {
        "message": "Admin logged out successfully"
    }

