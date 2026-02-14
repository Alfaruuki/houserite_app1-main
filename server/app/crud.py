from sqlalchemy.orm import Session
from sqlalchemy import and_, or_
from uuid import UUID
from typing import Optional
from . import models, schemas


# Property CRUD operations
def create_property(db: Session, property: schemas.PropertyCreate, user_id: UUID):
    """Create a new property"""
    total_price = property.price
    
    # Only add service_charge_percentage to total_price
    # service_charge_percentage is already in percentage format (e.g., 10 for 10%, not 0.10)
    # Don't add houserite_charges if service_charge_percentage is provided (to avoid double-counting)
    if property.service_charge_percentage and property.service_charge_percentage > 0:
        total_price += (property.price * property.service_charge_percentage / 100)
    elif property.houserite_charges and property.houserite_charges > 0:
        # Only use houserite_charges if service_charge_percentage is not provided
        total_price += property.houserite_charges
    
    db_property = models.Property(
        user_id=user_id,
        title=property.title,
        description=property.description,
        location=property.location,
        listing_type=property.listing_type,
        price=property.price,
        size=property.size,
        bedrooms=property.bedrooms,
        bathrooms=property.bathrooms,
        amenities=property.amenities or [],
        image_urls=property.image_urls or [],
        houserite_charges=property.houserite_charges or 0,
        service_charge_percentage=property.service_charge_percentage or 0,
        total_price=total_price,
    )
    db.add(db_property)
    db.commit()
    db.refresh(db_property)
    return db_property


def get_property(db: Session, property_id: UUID):
    """Get a single property by ID"""
    return db.query(models.Property).filter(models.Property.id == property_id).first()


def get_properties(
    db: Session,
    skip: int = 0,
    limit: int = 20,
    status: Optional[str] = None,
    listing_type: Optional[str] = None,
    min_price: Optional[float] = None,
    max_price: Optional[float] = None,
    location: Optional[str] = None,
    search: Optional[str] = None,
):
    """Get properties with filtering"""
    query = db.query(models.Property)
    
    # Filter by status (if specified)
    if status:
        query = query.filter(models.Property.status == status)
    
    # Filter by listing type
    if listing_type:
        query = query.filter(models.Property.listing_type == listing_type)
    
    # Filter by price range
    if min_price is not None:
        query = query.filter(models.Property.total_price >= min_price)
    
    if max_price is not None:
        query = query.filter(models.Property.total_price <= max_price)
    
    # Filter by location
    if location:
        query = query.filter(models.Property.location.ilike(f"%{location}%"))
    
    # Search in title and description
    if search:
        query = query.filter(
            or_(
                models.Property.title.ilike(f"%{search}%"),
                models.Property.description.ilike(f"%{search}%"),
            )
        )
    
    # Order by newest first
    query = query.order_by(models.Property.created_at.desc())
    
    return query.offset(skip).limit(limit).all()


def get_user_properties(db: Session, user_id: UUID, skip: int = 0, limit: int = 20, status: str = None, 
                       listing_type: str = None, min_price: float = None, max_price: float = None,
                       location: str = None, search: str = None):
    """Get all properties for a specific user with optional filtering"""
    query = db.query(models.Property).filter(models.Property.user_id == user_id)
    
    # Apply filters
    if status:
        query = query.filter(models.Property.status == status)
    if listing_type:
        query = query.filter(models.Property.listing_type == listing_type)
    if min_price is not None:
        query = query.filter(models.Property.price >= min_price)
    if max_price is not None:
        query = query.filter(models.Property.price <= max_price)
    if location:
        query = query.filter(models.Property.location.ilike(f"%{location}%"))
    if search:
        query = query.filter(
            (models.Property.title.ilike(f"%{search}%")) |
            (models.Property.description.ilike(f"%{search}%"))
        )
    
    return (
        query
        .order_by(models.Property.created_at.desc())
        .offset(skip)
        .limit(limit)
        .all()
    )


def update_property(db: Session, property_id: UUID, property_update: schemas.PropertyUpdate):
    """Update a property"""
    db_property = db.query(models.Property).filter(models.Property.id == property_id).first()
    
    if not db_property:
        return None
    
    update_data = property_update.dict(exclude_unset=True)
    
    # Recalculate total_price if price or charges change
    if "price" in update_data or "houserite_charges" in update_data or "service_charge_percentage" in update_data:
        price = update_data.get("price", db_property.price)
        houserite_charges = update_data.get("houserite_charges", db_property.houserite_charges)
        service_charge_percentage = update_data.get("service_charge_percentage", db_property.service_charge_percentage)
        
        total_price = price
        # Only add service_charge_percentage to total_price
        # Don't add houserite_charges if service_charge_percentage is provided (to avoid double-counting)
        if service_charge_percentage and service_charge_percentage > 0:
            total_price += (price * service_charge_percentage / 100)
        elif houserite_charges and houserite_charges > 0:
            # Only use houserite_charges if service_charge_percentage is not provided
            total_price += houserite_charges
        
        update_data["total_price"] = total_price
    
    for field, value in update_data.items():
        setattr(db_property, field, value)
    
    db.commit()
    db.refresh(db_property)
    return db_property


def delete_property(db: Session, property_id: UUID):
    """Delete a property"""
    db_property = db.query(models.Property).filter(models.Property.id == property_id).first()
    
    if db_property:
        db.delete(db_property)
        db.commit()
        return True
    return False


def increment_property_views(db: Session, property_id: UUID):
    """Increment the view count for a property"""
    db_property = db.query(models.Property).filter(models.Property.id == property_id).first()
    
    if db_property:
        db_property.views_count += 1
        db.commit()
        db.refresh(db_property)
        return db_property
    return None


def approve_property(db: Session, property_id: UUID):
    """Approve a property (admin only)"""
    db_property = db.query(models.Property).filter(models.Property.id == property_id).first()
    
    if db_property:
        db_property.status = "approved"
        db.commit()
        db.refresh(db_property)
        return db_property
    return None


def reject_property(db: Session, property_id: UUID, reason: str = None):
    """Reject a property (admin only)"""
    db_property = db.query(models.Property).filter(models.Property.id == property_id).first()
    
    if db_property:
        db_property.status = "rejected"
        if reason:
            db_property.admin_notes = reason
        db.commit()
        db.refresh(db_property)
        return db_property
    return None
