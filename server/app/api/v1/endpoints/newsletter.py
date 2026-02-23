from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError
from app.database import get_db
from app.models import NewsletterSubscriber
from app.schemas import NewsletterSubscriberCreate, NewsletterSubscriberResponse
import logging

router = APIRouter(prefix="/newsletter", tags=["Newsletter"])
logger = logging.getLogger(__name__)

@router.post("/subscribe", response_model=NewsletterSubscriberResponse, status_code=status.HTTP_201_CREATED)
async def subscribe_newsletter(
    subscriber: NewsletterSubscriberCreate,
    db: Session = Depends(get_db)
):
    """
    Subscribe to newsletter with email.
    Users can optionally provide their name.
    """
    try:
        # Check if already subscribed
        existing = db.query(NewsletterSubscriber).filter(
            NewsletterSubscriber.email == subscriber.email.lower()
        ).first()
        
        if existing:
            if existing.is_active:
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail="Email is already subscribed to the newsletter"
                )
            else:
                # Reactivate if previously unsubscribed
                existing.is_active = True
                existing.unsubscribed_at = None
                db.commit()
                db.refresh(existing)
                return existing
        
        # Create new subscriber
        new_subscriber = NewsletterSubscriber(
            email=subscriber.email.lower(),
            name=subscriber.name
        )
        
        db.add(new_subscriber)
        db.commit()
        db.refresh(new_subscriber)
        
        logger.info(f"📧 New newsletter subscriber: {subscriber.email}")
        return new_subscriber
        
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Email is already subscribed"
        )
    except Exception as e:
        db.rollback()
        logger.error(f"❌ Error subscribing to newsletter: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to subscribe to newsletter"
        )

@router.post("/unsubscribe/{email}")
async def unsubscribe_newsletter(email: str, db: Session = Depends(get_db)):
    """
    Unsubscribe from newsletter by email.
    """
    try:
        subscriber = db.query(NewsletterSubscriber).filter(
            NewsletterSubscriber.email == email.lower()
        ).first()
        
        if not subscriber:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Email not found in newsletter subscribers"
            )
        
        subscriber.is_active = False
        from datetime import datetime
        subscriber.unsubscribed_at = datetime.utcnow()
        db.commit()
        
        logger.info(f"📧 Newsletter unsubscribed: {email}")
        return {"message": "Successfully unsubscribed from newsletter"}
        
    except HTTPException:
        raise
    except Exception as e:
        db.rollback()
        logger.error(f"❌ Error unsubscribing from newsletter: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to unsubscribe from newsletter"
        )

@router.get("/subscribers", response_model=list[NewsletterSubscriberResponse])
async def get_active_subscribers(db: Session = Depends(get_db)):
    """
    Get all active newsletter subscribers (admin only).
    """
    try:
        subscribers = db.query(NewsletterSubscriber).filter(
            NewsletterSubscriber.is_active == True
        ).all()
        
        return subscribers
        
    except Exception as e:
        logger.error(f"❌ Error fetching subscribers: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to fetch subscribers"
        )

@router.get("/subscribers/count")
async def get_subscriber_count(db: Session = Depends(get_db)):
    """
    Get count of active newsletter subscribers.
    """
    try:
        count = db.query(NewsletterSubscriber).filter(
            NewsletterSubscriber.is_active == True
        ).count()
        
        return {"total_subscribers": count}
        
    except Exception as e:
        logger.error(f"❌ Error counting subscribers: {str(e)}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to count subscribers"
        )
