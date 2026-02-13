from pydantic import BaseModel, Field
from typing import Optional, List
from datetime import datetime
from uuid import UUID


class MessageSchema(BaseModel):
    message: str
    sender_id: Optional[str] = None
    is_admin: bool = False
    is_read: bool = False
    timestamp: datetime


class ConversationBase(BaseModel):
    property_id: Optional[str] = None
    property_title: str
    property_location: Optional[str] = None
    user_name: Optional[str] = None
    user_email: Optional[str] = None


class ConversationCreate(ConversationBase):
    pass


class ConversationResponse(ConversationBase):
    id: UUID
    user_id: UUID
    messages: List[dict] = []
    last_message_time: datetime
    is_read: bool
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True


class MessageSendRequest(BaseModel):
    message: str
    is_admin: bool = False


class ConversationListResponse(BaseModel):
    id: UUID
    property_id: Optional[str]
    property_title: str
    property_location: Optional[str]
    user_name: str
    user_email: str
    user_id: UUID
    last_message: Optional[str] = None
    last_message_time: datetime
    is_read: bool
    unread_count: int = 0
    
    class Config:
        from_attributes = True
