from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from uuid import UUID
from typing import List
from datetime import datetime
from dotenv import load_dotenv

from .... import models
from ....database import get_db
from ..security import get_current_user
from ....conversation_schemas import (
    ConversationResponse,
    ConversationListResponse,
    MessageSendRequest,
)

load_dotenv()

router = APIRouter(prefix="/admin/conversations", tags=["admin-conversations"])


@router.get("", response_model=List[ConversationListResponse])
async def list_all_conversations(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
    skip: int = Query(0, ge=0),
    limit: int = Query(50, ge=1, le=100),
):
    """Get all conversations (admin only)"""
    if not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Only admins can access this endpoint")
    
    try:
        conversations = db.query(models.Conversation).order_by(
            models.Conversation.last_message_time.desc()
        ).offset(skip).limit(limit).all()
        
        result = []
        for conv in conversations:
            # Count unread messages from users (is_admin=false and is_read=false)
            unread_count = 0
            if conv.messages:
                print(f"[ADMIN] Checking conversation {conv.property_title}:")
                for i, msg in enumerate(conv.messages):
                    is_admin = msg.get("is_admin")
                    is_read = msg.get("is_read")
                    print(f"  Message {i}: is_admin={is_admin}, is_read={is_read}")
                    if not is_admin and not is_read:
                        unread_count += 1
                print(f"  -> Total unread: {unread_count}")
            
            result.append(
                ConversationListResponse(
                    id=conv.id,
                    property_id=conv.property_id,
                    property_title=conv.property_title,
                    property_location=conv.property_location,
                    user_name=conv.user_name,
                    user_email=conv.user_email,
                    user_id=conv.user_id,
                    last_message=conv.messages[-1].get("message") if conv.messages else None,
                    last_message_time=conv.last_message_time,
                    is_read=conv.is_read,
                    unread_count=unread_count,
                )
            )
        
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error fetching conversations: {str(e)}")


@router.get("/{conversation_id}", response_model=ConversationResponse)
async def get_conversation_detail(
    conversation_id: UUID,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    """Get a specific conversation detail (admin only)"""
    if not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Only admins can access this endpoint")
    
    try:
        conversation = db.query(models.Conversation).filter(
            models.Conversation.id == conversation_id
        ).first()
        
        if not conversation:
            raise HTTPException(status_code=404, detail="Conversation not found")
        
        return conversation
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error fetching conversation: {str(e)}")


@router.post("/{conversation_id}/messages", status_code=201)
async def send_admin_message(
    conversation_id: UUID,
    message_data: MessageSendRequest,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    """Send an admin message in a conversation"""
    if not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Only admins can send messages")
    
    try:
        conversation = db.query(models.Conversation).filter(
            models.Conversation.id == conversation_id
        ).first()
        
        if not conversation:
            raise HTTPException(status_code=404, detail="Conversation not found")
        
        new_message = {
            "message": message_data.message,
            "sender_id": str(current_user.id),
            "is_admin": True,
            "is_read": False,
            "timestamp": datetime.utcnow().isoformat(),
        }
        
        if conversation.messages is None:
            conversation.messages = []
        else:
            # Make a copy to ensure SQLAlchemy detects the change
            conversation.messages = list(conversation.messages)
        
        conversation.messages.append(new_message)
        conversation.last_message_time = datetime.utcnow()
        
        # Mark the relationship as modified so SQLAlchemy knows to update it
        from sqlalchemy.orm import attributes
        attributes.flag_modified(conversation, "messages")
        
        db.commit()
        db.refresh(conversation)
        
        print(f"Admin message saved. Conversation now has {len(conversation.messages)} messages")
        
        return {
            "status": "success",
            "message": "Message sent",
            "conversation_id": str(conversation_id),
            "message_count": len(conversation.messages),
        }
    except HTTPException:
        raise
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail=f"Error sending message: {str(e)}")


@router.put("/{conversation_id}/mark-read", status_code=200)
async def mark_admin_conversation_as_read(
    conversation_id: UUID,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    """Mark all user messages in a conversation as read (admin only)"""
    if not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Only admins can perform this action")
    
    try:
        conversation = db.query(models.Conversation).filter(
            models.Conversation.id == conversation_id
        ).first()
        
        if not conversation:
            raise HTTPException(status_code=404, detail="Conversation not found")
        
        # Mark all user messages as read
        if conversation.messages:
            for msg in conversation.messages:
                if not msg.get("is_admin"):
                    msg["is_read"] = True
            # Mark as modified so SQLAlchemy knows to update it
            from sqlalchemy.orm import attributes
            attributes.flag_modified(conversation, "messages")
        
        conversation.is_read = True
        db.commit()
        db.refresh(conversation)
        
        return {
            "status": "success",
            "message": "Conversation marked as read",
        }
    except HTTPException:
        raise
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail=f"Error marking conversation as read: {str(e)}")
