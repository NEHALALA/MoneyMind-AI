
from collections import defaultdict
from datetime import date, datetime

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from google.genai import errors as genai_errors
from sqlalchemy.orm import Session

from app.database import get_db
from app.models.transaction import Transaction
from app.models.chat import ChatConversation, ChatMessage
from app.services.ai_service import generate_ai_response
from app.core.dependencies import get_current_user
from app.models.user import User


router = APIRouter(prefix="/ai", tags=["AI Money Coach"])


class ChatRequest(BaseModel):
    question: str = Field(min_length=1, max_length=1000)
    conversation_id: str | None = None
class GuestChatRequest(BaseModel):
    question: str = Field(min_length=1, max_length=1000)
    history: list[dict[str, str]] = Field(default_factory=list)

def build_financial_summary(db: Session, user_id: str) -> dict:
    today = date.today()

    rows = (
        db.query(Transaction)
        .filter(Transaction.user_id == user_id)
        .all()
    )

    monthly_income = 0.0
    monthly_expenses = 0.0
    all_time_income = 0.0
    all_time_expenses = 0.0
    category_totals = defaultdict(float)

    for transaction in rows:
        amount = float(transaction.amount)

        transaction_date = (
            transaction.date.date()
            if hasattr(transaction.date, "date")
            else transaction.date
        )

        if transaction.is_income:
            all_time_income += amount
        else:
            all_time_expenses += amount

        if (
            transaction_date
            and transaction_date.year == today.year
            and transaction_date.month == today.month
        ):
            if transaction.is_income:
                monthly_income += amount
            else:
                monthly_expenses += amount
                category = transaction.category or "Other"
                category_totals[category] += amount

    return {
        "month": today.strftime("%B %Y"),
        "monthly_income": round(monthly_income, 2),
        "monthly_expenses": round(monthly_expenses, 2),
        "monthly_net_cash_flow": round(
            monthly_income - monthly_expenses, 2
        ),
        "all_time_income": round(all_time_income, 2),
        "all_time_expenses": round(all_time_expenses, 2),
        "all_time_net_cash_flow": round(
            all_time_income - all_time_expenses, 2
        ),
        "monthly_expenses_by_category": dict(
            sorted(
                category_totals.items(),
                key=lambda item: item[1],
                reverse=True,
            )
        ),
        "transaction_count": len(rows),
    }


@router.get("/analysis")
def get_spending_analysis(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    summary = build_financial_summary(db, current_user.id)

    prompt = f"""
You are MoneyMind, a helpful personal budgeting coach.

Analyze the following calculated financial summary:
{summary}

Write a clear response with these headings:
1. Financial snapshot
2. Biggest spending categories
3. Three practical saving suggestions
4. One goal for next month

Rules:
- Use the supplied figures; do not invent financial data.
- Mention when there is insufficient data to draw a conclusion.
- Do not shame the user or make guarantees.
- Provide general budgeting education, not investment or credit advice.
- Clearly distinguish observed figures from suggestions.
- Keep the answer concise and easy to read.
"""

    try:
        answer = generate_ai_response(prompt)
        return {
            "summary": summary,
            "analysis": answer,
        }

    except genai_errors.APIError as exc:
        if getattr(exc, "code", None) in (429, 503, 504):
            raise HTTPException(
                status_code=503,
                detail=(
                    "MoneyMind AI is temporarily busy. "
                    "Please try again in a moment."
                ),
            ) from exc

        raise HTTPException(
            status_code=502,
            detail="Gemini could not generate a response. Please try again.",
        ) from exc

    except RuntimeError as exc:
        raise HTTPException(
            status_code=503,
            detail=str(exc),
        ) from exc

    except Exception as exc:
        print(
            f"Unexpected analysis error: "
            f"{type(exc).__name__}: {exc}"
        )
        raise HTTPException(
            status_code=502,
            detail="The AI service could not generate an analysis.",
        ) from exc


@router.post("/chat")
def chat_with_money_coach(
    request: ChatRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    conversation = (
    db.query(ChatConversation)
    .filter(
        ChatConversation.id == request.conversation_id,
        ChatConversation.user_id == current_user.id,
    )
    .first()
)

    # Find the conversation if an ID was provided.
    if request.conversation_id:
        conversation = (
            db.query(ChatConversation)
            .filter(
                ChatConversation.id == request.conversation_id
            )
            .first()
        )

        if conversation is None:
            raise HTTPException(
                status_code=404,
                detail="Conversation not found.",
            )

    summary = build_financial_summary(db, current_user.id)

    # Load earlier messages to provide conversational context.
    history = []

    if conversation:
        previous_messages = (
            db.query(ChatMessage)
            .filter(
                ChatMessage.conversation_id == conversation.id
            )
            .order_by(ChatMessage.created_at.asc())
            .all()
        )

        history = [
            {
                "role": message.role,
                "content": message.content,
            }
            for message in previous_messages
        ]

    history_text = "\n".join(
        f"{'User' if message['role'] == 'user' else 'Assistant'}: "
        f"{message['content']}"
        for message in history
    )

    prompt = f"""
You are MoneyMind, a friendly personal budgeting coach.

The user's calculated financial summary is:
{summary}

Previous conversation:
{history_text or "No previous messages."}

The user's latest message is:
{request.question}

Response guidelines:
- If the user greets you or makes casual conversation,
  respond naturally and briefly.
- Do not repeat financial figures unless relevant.
- For financial questions, use the supplied summary accurately.
- Never invent transactions, balances, income, expenses,
  or spending categories.
- Explain when information is missing.
- When possible, connect saving suggestions to actual spending categories.
- Keep advice practical, respectful, and non-judgmental.
- Do not guarantee financial results or claim to be a
  certified financial adviser.
- Keep the response concise and easy to understand.
"""

    try:
        answer = generate_ai_response(prompt)

        # Save both messages when a conversation is supplied.
        if conversation:
            user_message = ChatMessage(
                conversation_id=conversation.id,
                role="user",
                content=request.question,
            )

            assistant_message = ChatMessage(
                conversation_id=conversation.id,
                role="assistant",
                content=answer,
            )

            db.add_all([user_message, assistant_message])

            # Use the first question as the conversation title.
            if conversation.title == "New Chat":
                conversation.title = request.question[:60]

            conversation.updated_at = datetime.now()

            db.commit()

        return {
            "question": request.question,
            "answer": answer,
            "conversation_id": (
                conversation.id if conversation else None
            ),
        }

    except genai_errors.APIError as exc:
        db.rollback()

        if getattr(exc, "code", None) == 429:
            raise HTTPException(
                status_code=429,
                detail=(
                    "Gemini API quota exceeded. "
                    "Please try again after your quota resets."
                ),
            ) from exc

        raise HTTPException(
            status_code=502,
            detail="Gemini could not answer your question.",
        ) from exc

    except RuntimeError as exc:
        db.rollback()

        raise HTTPException(
            status_code=503,
            detail=str(exc),
        ) from exc

    except Exception as exc:
        db.rollback()
        print(
            f"Unexpected chat error: "
            f"{type(exc).__name__}: {exc}"
        )

        raise HTTPException(
            status_code=502,
            detail="The AI service could not answer your question.",
        ) from exc
@router.post("/guest-chat")
def guest_chat_with_money_coach(request: GuestChatRequest):

    # Limit conversation history to the most recent 10 messages.
    history = request.history[-10:]

    # Validate and format conversation history.
    history_text = "\n".join(
        f"{'User' if message.get('role') == 'user' else 'Assistant'}: "
        f"{message.get('content', '')[:1000]}"
        for message in history
        if message.get('role') in ("user", "assistant")
    )

    prompt = f"""
You are MoneyMind, a friendly personal budgeting coach.

You are chatting with a guest user.
You do not have access to the user's financial transactions or account.

Previous conversation:
{history_text or "No previous messages."}

Latest user message:
{request.question}

Guidelines:
- Respond naturally and helpfully.
- Give general budgeting and financial education.
- Never invent the user's income, expenses, balances, or transactions.
- If actual financial information is needed, ask the user to provide it.
- Do not guarantee financial results.
- Do not claim to be a certified financial adviser.
- Keep responses concise and easy to understand.
"""

    try:
        answer = generate_ai_response(prompt)

        return {
            "question": request.question,
            "answer": answer,
        }

    except genai_errors.APIError as exc:
        if getattr(exc, "code", None) == 429:
            raise HTTPException(
                status_code=429,
                detail="AI usage limit reached. Please try again later.",
            ) from exc

        raise HTTPException(
            status_code=502,
            detail="Gemini could not answer your question.",
        ) from exc

    except RuntimeError as exc:
        raise HTTPException(
            status_code=503,
            detail="The AI service is temporarily unavailable.",
        ) from exc

    except Exception as exc:
        print(f"Unexpected guest chat error: {type(exc).__name__}: {exc}")

        raise HTTPException(
            status_code=502,
            detail="The AI service could not answer your question.",
        ) from exc