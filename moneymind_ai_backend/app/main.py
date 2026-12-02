
from fastapi import FastAPI
from app.routes import ai
from app.database import Base, engine
from app.models.transaction import Transaction
from app.routes.transactions import router as transactions_router
from app.models.chat import ChatConversation, ChatMessage
from app.routes.chat import router as chat_router
from app.models.user import User
from app.routes.auth import router as auth_router
from app.routes.admin import router as admin_router


Base.metadata.create_all(bind=engine)



app = FastAPI(
    title="MoneyMind AI API",
    description="Backend API for personal finance tracking",
    version="1.0.0",
)

app.include_router(transactions_router)
app.include_router(chat_router)
app.include_router(ai.router)
app.include_router(auth_router)
app.include_router(admin_router)

@app.get("/")
def home():
    return {
        "message": "Welcome to MoneyMind AI",
        "status": "running",
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "service": "MoneyMind AI Backend",
    }
