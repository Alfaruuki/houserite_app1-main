from fastapi import APIRouter, Depends, HTTPException, Query, Header
from sqlalchemy.orm import Session
from uuid import UUID
from typing import List, Optional
from jose import JWTError, jwt
import os
from dotenv import load_dotenv

from .... import crud, schemas, models
from ....database import get_db
from ..security import get_current_user

load_dotenv()
SECRET_KEY = os.getenv("SECRET_KEY")
ALGORITHM = os.getenv("ALGORITHM", "HS256")

router = APIRouter(prefix="/properties", tags=["properties"])


# ANALYTICS ENDPOINTS - Must come FIRST before generic /{property_id} route
@router.get("/count", tags=["analytics"])
async def get_property_count(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    """Get total property count - Authenticated users"""
    count = db.query(models.Property).count()
    return {"count": count}


@router.get("/count-by-status", tags=["analytics"])
async def get_property_count_by_status(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    """Get property count by status - Authenticated users"""
    from sqlalchemy import func
    
    results = db.query(
        models.Property.status,
        func.count(models.Property.id).label('count')
    ).group_by(models.Property.status).all()
    
    counts = {status: count for status, count in results}
    return counts


@router.get("/count-by-type", tags=["analytics"])
async def get_property_count_by_type(
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    """Get property count by listing type - Authenticated users"""
    from sqlalchemy import func
    
    results = db.query(
        models.Property.listing_type,
        func.count(models.Property.id).label('count')
    ).group_by(models.Property.listing_type).all()
    
    counts = {listing_type: count for listing_type, count in results}
    return counts


def extract_user_from_token(authorization: Optional[str] = Header(None), db: Session = None) -> Optional[models.User]:
    """Extract user from Authorization header if present"""
    if not authorization or not db:
        return None
    
    try:
        scheme, token = authorization.split()
        if scheme.lower() != "bearer":
            return None
        
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        user_id: str = payload.get("sub")
        if user_id is None:
            return None
        
        user = db.query(models.User).filter(models.User.id == user_id).first()
        if user is None or not user.is_active:
            return None
        
        return user
    except (ValueError, JWTError):
        return None


@router.get("", response_model=List[schemas.PropertyListResponse])
async def list_properties(
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    status: Optional[str] = Query(None),
    listing_type: str = Query(None),
    min_price: float = Query(None),
    max_price: float = Query(None),
    location: str = Query(None),
    search: str = Query(None),
    authorization: Optional[str] = Header(None),
):
    """
    Get properties with optional filtering
    
    If authenticated as admin, returns all properties (all statuses).
    If authenticated as regular user, returns the user's own properties.
    If not authenticated, returns approved properties only.
    
    Query parameters:
    - skip: Number of properties to skip (pagination)
    - limit: Number of properties to return (max 100)
    - status: Filter by status (approved, pending, sold, rejected)
    - listing_type: Filter by type (Sale, Rental, Lease, Pre Sale)
    - min_price: Minimum price filter
    - max_price: Maximum price filter
    - location: Filter by location (substring search)
    - search: Search in title and description
    """
    # Try to extract user from authorization header
    current_user = extract_user_from_token(authorization, db)
    
    # If user is admin, get all properties
    if current_user and current_user.is_admin:
        properties = crud.get_properties(
            db,
            skip=skip,
            limit=limit,
            status=status,
            listing_type=listing_type,
            min_price=min_price,
            max_price=max_price,
            location=location,
            search=search,
        )
    # If user is authenticated (non-admin), get their properties filtered by status
    elif current_user:
        properties = crud.get_user_properties(
            db,
            user_id=current_user.id,
            skip=skip,
            limit=limit,
            status=status,
            listing_type=listing_type,
            min_price=min_price,
            max_price=max_price,
            location=location,
            search=search,
        )
    else:
        # If not authenticated, return only approved properties
        properties = crud.get_properties(
            db,
            skip=skip,
            limit=limit,
            status="approved",
            listing_type=listing_type,
            min_price=min_price,
            max_price=max_price,
            location=location,
            search=search,
        )
    return properties


@router.get("/{property_id}", response_model=schemas.PropertyResponse)
async def get_property(property_id: UUID, db: Session = Depends(get_db)):
    """Get a single property by ID"""
    db_property = crud.get_property(db, property_id)
    if not db_property:
        raise HTTPException(status_code=404, detail="Property not found")
    return db_property


@router.post("", response_model=schemas.PropertyResponse, status_code=201)
async def create_property(
    property: schemas.PropertyCreate,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Create a new property"""
    db_property = crud.create_property(db, property, current_user.id)
    return db_property


@router.put("/{property_id}", response_model=schemas.PropertyResponse)
async def update_property(
    property_id: UUID,
    property_update: schemas.PropertyUpdate,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Update a property (owner or admin only)"""
    db_property = crud.get_property(db, property_id)
    
    if not db_property:
        raise HTTPException(status_code=404, detail="Property not found")
    
    # Check if user is owner or admin
    if db_property.user_id != current_user.id and not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Not authorized to update this property")
    
    updated_property = crud.update_property(db, property_id, property_update)
    return updated_property


@router.delete("/{property_id}", status_code=204)
async def delete_property(
    property_id: UUID,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Delete a property (owner or admin only)"""
    db_property = crud.get_property(db, property_id)
    
    if not db_property:
        raise HTTPException(status_code=404, detail="Property not found")
    
    # Check if user is owner or admin
    if db_property.user_id != current_user.id and not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Not authorized to delete this property")
    
    crud.delete_property(db, property_id)
    return None


@router.post("/{property_id}/views", response_model=schemas.PropertyResponse)
async def increment_property_views(property_id: UUID, db: Session = Depends(get_db)):
    """Increment the view count for a property"""
    db_property = crud.increment_property_views(db, property_id)
    if not db_property:
        raise HTTPException(status_code=404, detail="Property not found")
    return db_property


@router.get("/user/my-properties", response_model=List[schemas.PropertyResponse])
async def get_my_properties(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
):
    """Get all properties created by current user"""
    properties = crud.get_user_properties(db, current_user.id, skip=skip, limit=limit)
    return properties


# Admin endpoints
@router.get("/admin/pending", response_model=List[schemas.PropertyResponse])
async def get_pending_properties(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
):
    """Get all pending properties (admin only)"""
    if not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Admin access required")
    
    properties = crud.get_properties(
        db,
        skip=skip,
        limit=limit,
        status="pending",
    )
    return properties


@router.get("/admin/all", response_model=List[schemas.PropertyResponse])
async def get_all_properties(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    status: str = Query(None),
    listing_type: str = Query(None),
    min_price: float = Query(None),
    max_price: float = Query(None),
    location: str = Query(None),
    search: str = Query(None),
):
    """Get all properties with filtering (admin only)"""
    if not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Admin access required")
    
    properties = crud.get_properties(
        db,
        skip=skip,
        limit=limit,
        status=status,
        listing_type=listing_type,
        min_price=min_price,
        max_price=max_price,
        location=location,
        search=search,
    )
    return properties
@router.put("/{property_id}/approve", response_model=schemas.PropertyResponse)
async def approve_property(
    property_id: UUID,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Approve a property (admin only)"""
    if not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Admin access required")
    
    db_property = crud.approve_property(db, property_id)
    if not db_property:
        raise HTTPException(status_code=404, detail="Property not found")

    # Send push notification to property owner if possible
    owner = db.query(models.User).filter(models.User.id == db_property.user_id).first()
    if owner and owner.fcm_token and owner.notifications_enabled and owner.property_alerts_enabled:
        from app.services.notification_service import FirebaseNotificationService
        FirebaseNotificationService.send_notification(
            fcm_token=owner.fcm_token,
            title="Your property has been approved!",
            body=f"Congratulations! Your property '{db_property.title}' has been approved and is now live.",
            notification_type="property_alert",
            data={"property_id": str(db_property.id)}
        )
    return db_property


@router.put("/{property_id}/reject", response_model=schemas.PropertyResponse)
async def reject_property(
    property_id: UUID,
    reason: str = Query(None),
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Reject a property (admin only)"""
    if not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Admin access required")
    
    db_property = crud.reject_property(db, property_id, reason=reason)
    if not db_property:
        raise HTTPException(status_code=404, detail="Property not found")
    return db_property

