from sqlalchemy import Column, Integer, String, Boolean, DateTime, Date, Float, JSON, ForeignKey
from sqlalchemy.dialects.postgresql import UUID, ARRAY
import uuid
from datetime import datetime
from .database import Base

class User(Base):
    __tablename__ = "users"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    email = Column(String, unique=True, nullable=False, index=True)
    first_name = Column(String, nullable=False)
    last_name = Column(String, nullable=False)
    hashed_password = Column(String, nullable=False)
    address = Column(String)
    city = Column(String)
    state = Column(String)
    phone_number = Column(String)
    date_of_birth = Column(Date)
    user_type = Column(String, nullable=False)  # 'Buyer', 'Agent', 'Landlord'
    is_active = Column(Boolean, default=True)
    is_admin = Column(Boolean, default=False)
    email_verified = Column(Boolean, default=False)
    profile_picture_url = Column(String, nullable=True)  # Add this for profile image
    
    # OTP verification fields
    otp_code = Column(String, nullable=True)  # Temporary OTP code
    otp_created_at = Column(DateTime, nullable=True)  # When OTP was generated
    
    # FCM and Notification Preferences
    fcm_token = Column(String, nullable=True)  # Firebase Cloud Messaging token
    notifications_enabled = Column(Boolean, default=True)
    property_alerts_enabled = Column(Boolean, default=True)
    message_alerts_enabled = Column(Boolean, default=True)
    newsletter_enabled = Column(Boolean, default=False)
    
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)


class Property(Base):
    __tablename__ = "properties"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=False, index=True)
    title = Column(String, nullable=False, index=True)
    description = Column(String)
    location = Column(String, nullable=False, index=True)
    listing_type = Column(String, nullable=False)  # Sale, Rental, Lease, Pre Sale
    price = Column(Float, nullable=False)
    status = Column(String, default="pending", index=True)  # pending, approved, sold, rejected
    image_urls = Column(ARRAY(String), default=[])
    amenities = Column(ARRAY(String), default=[])
    size = Column(Float)  # in square feet/meters
    bedrooms = Column(Integer)
    bathrooms = Column(Integer)
    total_price = Column(Float)  # price + charges
    houserite_charges = Column(Float, default=0)  # service fee
    service_charge_percentage = Column(Float, default=0)  # percentage added
    views_count = Column(Integer, default=0)
    created_at = Column(DateTime, default=datetime.utcnow, index=True)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)


class Conversation(Base):
    __tablename__ = "conversations"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=False, index=True)
    property_id = Column(String, nullable=True, index=True)  # Can be 'general_support_...' for general support
    property_title = Column(String, nullable=False)
    property_location = Column(String, nullable=True)
    user_name = Column(String, nullable=False)
    user_email = Column(String, nullable=False)
    messages = Column(JSON, default=[])  # List of message dicts: {message, sender_id, is_admin, is_read, timestamp}
    last_message_time = Column(DateTime, default=datetime.utcnow, index=True)
    is_read = Column(Boolean, default=False)
    created_at = Column(DateTime, default=datetime.utcnow, index=True)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

class Career(Base):
    __tablename__ = "careers"
    
    id = Column(String, primary_key=True, index=True)
    type = Column(String, nullable=False, index=True)  # 'job' or 'internship'
    title = Column(String, nullable=False)
    description = Column(String)
    requirements = Column(String)
    location = Column(String)
    # For jobs
    salary_range = Column(String)
    job_type = Column(String)  # Full-time, Part-time, Contract
    # For internships
    duration = Column(String)
    stipend = Column(String)
    created_at = Column(DateTime, default=datetime.utcnow, index=True)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)


class ContentManagement(Base):
    __tablename__ = "content_management"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    content_type = Column(String, nullable=False, unique=True, index=True)  # 'bank_details', 'terms', etc.
    content_data = Column(JSON, nullable=False)  # Flexible JSON data storage
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)


class Blog(Base):
    __tablename__ = "blogs"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    title = Column(String, nullable=False, index=True)
    description = Column(String)
    content = Column(String, nullable=False)
    category = Column(String, nullable=False, index=True)  # 'buying', 'investing', 'neighborhoods', etc.
    author = Column(String, nullable=False)
    read_time = Column(Integer, default=5)
    views_count = Column(Integer, default=0)
    is_published = Column(Boolean, default=True, index=True)
    tags = Column(ARRAY(String), default=[])
    featured_image_url = Column(String, nullable=True)
    slug = Column(String, unique=True, nullable=True, index=True)  # URL-friendly slug
    created_at = Column(DateTime, default=datetime.utcnow, index=True)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)


class NewsletterSubscriber(Base):
    __tablename__ = "newsletter_subscribers"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    email = Column(String, unique=True, nullable=False, index=True)
    name = Column(String, nullable=True)
    is_active = Column(Boolean, default=True)
    subscribed_at = Column(DateTime, default=datetime.utcnow)
    unsubscribed_at = Column(DateTime, nullable=True)

