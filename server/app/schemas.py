from pydantic import BaseModel, EmailStr, Field, validator
from typing import Optional, List
from datetime import date, datetime
from uuid import UUID

# User schemas
class UserBase(BaseModel):
    email: EmailStr
    first_name: str = Field(..., min_length=1, max_length=100)
    last_name: str = Field(..., min_length=1, max_length=100)

class UserCreate(UserBase):
    password: str = Field(..., min_length=6, max_length=100)
    address: Optional[str] = None
    city: Optional[str] = None
    state: Optional[str] = None
    phone_number: Optional[str] = None
    date_of_birth: Optional[date] = None
    user_type: str = Field(..., pattern="^(Buyer|Agent|Landlord)$")
    
    @validator('phone_number')
    def validate_phone_number(cls, v):
        if v and not v.replace('+', '').replace(' ', '').isdigit():
            raise ValueError('Invalid phone number format')
        return v

class UserResponse(UserBase):
    id: UUID
    user_type: str
    is_admin: bool
    email_verified: bool
    created_at: datetime
    profile_picture_url: Optional[str] = None
    
    class Config:
        from_attributes = True

# Auth schemas
class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user_type: str
    is_admin: bool

class LoginRequest(BaseModel):
    email: EmailStr
    password: str

class ForgotPasswordRequest(BaseModel):
    email: EmailStr

class ResetPasswordRequest(BaseModel):
    token: str  # OTP token
    new_password: str = Field(..., min_length=6)

class VerifyOTPRequest(BaseModel):
    email: EmailStr
    otp_code: str = Field(..., min_length=6, max_length=6)

class ResendOTPRequest(BaseModel):
    email: EmailStr

class CompleteSignupVerificationRequest(BaseModel):
    verification_token: str = Field(..., min_length=1)

# Property schemas
class PropertyBase(BaseModel):
    title: str = Field(..., min_length=5, max_length=200)
    description: Optional[str] = None
    location: str = Field(..., min_length=2)
    listing_type: str = Field(..., pattern="^(Sale|Rental|Lease|Pre Sale)$")
    price: float = Field(..., gt=0)
    size: Optional[float] = None
    bedrooms: Optional[int] = Field(None, ge=0)
    bathrooms: Optional[int] = Field(None, ge=0)
    amenities: Optional[List[str]] = None
    image_urls: Optional[List[str]] = None
    houserite_charges: Optional[float] = Field(0, ge=0)
    service_charge_percentage: Optional[float] = Field(0, ge=0, le=100)

class PropertyCreate(PropertyBase):
    pass

class PropertyUpdate(BaseModel):
    title: Optional[str] = None
    description: Optional[str] = None
    location: Optional[str] = None
    listing_type: Optional[str] = None
    price: Optional[float] = None
    status: Optional[str] = None
    size: Optional[float] = None
    bedrooms: Optional[int] = None
    bathrooms: Optional[int] = None
    amenities: Optional[List[str]] = None
    image_urls: Optional[List[str]] = None
    houserite_charges: Optional[float] = None
    service_charge_percentage: Optional[float] = None

class PropertyResponse(PropertyBase):
    id: UUID
    user_id: UUID
    status: str
    total_price: Optional[float]
    views_count: int
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True


# FCM and Notification schemas
class FCMTokenRegister(BaseModel):
    fcm_token: str = Field(..., min_length=1)

class NotificationPreferences(BaseModel):
    notifications_enabled: bool = True
    property_alerts_enabled: bool = True
    message_alerts_enabled: bool = True
    newsletter_enabled: bool = False

class NotificationPreferencesResponse(NotificationPreferences):
    class Config:
        from_attributes = True

class SendNotificationRequest(BaseModel):
    user_id: UUID
    title: str = Field(..., min_length=1, max_length=200)
    body: str = Field(..., min_length=1, max_length=1000)
    notification_type: str = Field(..., pattern="^(property_alert|message_alert|newsletter|admin_alert)$")
    data: Optional[dict] = None  # Additional payload data (property_id, etc)

class BroadcastNotificationRequest(BaseModel):
    title: str = Field(..., min_length=1, max_length=200)
    body: str = Field(..., min_length=1, max_length=1000)
    notification_type: str = Field(..., pattern="^(newsletter|system_alert)$")
    data: Optional[dict] = None

# Newsletter schemas
class NewsletterSubscriberBase(BaseModel):
    email: EmailStr
    name: Optional[str] = Field(None, max_length=100)

class NewsletterSubscriberCreate(NewsletterSubscriberBase):
    pass

class NewsletterSubscriberResponse(NewsletterSubscriberBase):
    id: UUID
    is_active: bool
    subscribed_at: datetime
    
    class Config:
        from_attributes = True

class PropertyListResponse(BaseModel):
    id: UUID
    title: str
    description: Optional[str]
    price: float
    total_price: Optional[float]
    location: str
    listing_type: str
    status: str
    size: Optional[float]
    bedrooms: Optional[int]
    bathrooms: Optional[int]
    amenities: Optional[List[str]]
    image_urls: Optional[List[str]]
    houserite_charges: Optional[float]
    service_charge_percentage: Optional[float]
    views_count: int
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True