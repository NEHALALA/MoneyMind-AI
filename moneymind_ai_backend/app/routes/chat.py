
from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.database import get_db
from app.models.chat import ChatConversation, ChatMessage
from app.models.user import User

router = APIRouter(prefix="/chat", tags=["Chat History"])


class ConversationCreate(BaseModel):
    title: str = Field(default="New Chat", max_length=150)


class MessageCreate(BaseModel):
    role: str = Field(pattern="^(user|assistant)$")
    content: str = Field(min_length=1, max_length=20000)


def conversation_to_dict(conversation: ChatConversation):
    return {
        "id": conversation.id,
        "title": conversation.title,
        "created_at": conversation.created_at.isoformat(),
        "updated_at": conversation.updated_at.isoformat(),
    }


def message_to_dict(message: ChatMessage):
    return {
        "id": message.id,
        "conversation_id": message.conversation_id,
        "role": message.role,
        "content": message.content,
        "created_at": message.created_at.isoformat(),
    }


def get_owned_conversation(
    conversation_id: str,
    db: Session,
    user_id: str,
) -> ChatConversation:
    conversation = (
        db.query(ChatConversation)
        .filter(
            ChatConversation.id == conversation_id,
            ChatConversation.user_id == user_id,
        )
        .first()
    )

    if conversation is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Conversation not found",
        )

    return conversation


@router.post("/conversations", status_code=status.HTTP_201_CREATED)
def create_conversation(
    payload: ConversationCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    conversation = ChatConversation(
        title=payload.title,
        user_id=current_user.id,
    )
    db.add(conversation)
    db.commit()
    db.refresh(conversation)
    return conversation_to_dict(conversation)


@router.get("/conversations")
def list_conversations(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    conversations = (
        db.query(ChatConversation)
        .filter(ChatConversation.user_id == current_user.id)
        .order_by(ChatConversation.updated_at.desc())
        .all()
    )
    return [conversation_to_dict(item) for item in conversations]


@router.get("/conversations/{conversation_id}")
def get_conversation(
    conversation_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    conversation = get_owned_conversation(
        conversation_id, db, current_user.id
    )

    return {
        **conversation_to_dict(conversation),
        "messages": [
            message_to_dict(item) for item in conversation.messages
        ],
    }


@router.post(
    "/conversations/{conversation_id}/messages",
    status_code=status.HTTP_201_CREATED,
)
def add_message(
    conversation_id: str,
    payload: MessageCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    conversation = get_owned_conversation(
        conversation_id, db, current_user.id
    )

    message = ChatMessage(
        conversation_id=conversation.id,
        role=payload.role,
        content=payload.content,
    )
    db.add(message)

    if payload.role == "user" and conversation.title == "New Chat":
        conversation.title = payload.content[:60]

    conversation.updated_at = datetime.now()

    db.commit()
    db.refresh(message)

    return message_to_dict(message)


@router.delete("/conversations/{conversation_id}")
def delete_conversation(
    conversation_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    conversation = get_owned_conversation(
        conversation_id, db, current_user.id
    )

    db.delete(conversation)
    db.commit()

    return {"message": "Conversation deleted successfully"}
