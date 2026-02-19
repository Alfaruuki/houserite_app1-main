"""
Admin Content Management Endpoints
Handles CRUD operations for website content like bank details, terms, etc.
"""

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.database import get_db
from app.models import ContentManagement, User
from app.api.v1.security import get_current_user
from typing import Dict, Any
from datetime import datetime

router = APIRouter(
    prefix="/admin",
    tags=["admin-content"],
)


@router.get("/bank-details")
async def get_bank_details(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> Dict[str, Any]:
    """
    Get bank details content
    Accessible to all authenticated users (for checkout page)
    """
    try:
        content = db.query(ContentManagement).filter(
            ContentManagement.content_type == "bank_details"
        ).first()
        
        if not content:
            # Return default bank details if not configured
            return {
                "bank_name": "Jaiz Bank",
                "account_number": "1234 5678 9012 3456",
                "account_name": "Houserite Ltd",
            }
        
        return content.content_data
    except Exception as e:
        # Return defaults on any error
        return {
            "bank_name": "Jaiz Bank",
            "account_number": "1234 5678 9012 3456",
            "account_name": "Houserite Ltd",
        }


@router.post("/bank-details")
async def update_bank_details(
    data: Dict[str, str],
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> Dict[str, Any]:
    """
    Update bank details content
    Only accessible to admins
    """
    # Verify admin access
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only admins can manage content",
        )
    
    # Validate required fields
    required_fields = ["bank_name", "account_number", "account_name"]
    for field in required_fields:
        if field not in data or not data[field].strip():
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Missing required field: {field}",
            )
    
    try:
        # Find existing content or create new
        content = db.query(ContentManagement).filter(
            ContentManagement.content_type == "bank_details"
        ).first()
        
        if content:
            content.content_data = data
            content.updated_at = datetime.utcnow()
        else:
            content = ContentManagement(
                content_type="bank_details",
                content_data=data,
            )
            db.add(content)
        
        db.commit()
        db.refresh(content)
        
        return {
            "message": "Bank details updated successfully",
            "data": content.content_data,
        }
    except Exception as e:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error updating bank details: {str(e)}",
        )


@router.get("/content/{content_type}")
async def get_content(
    content_type: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> Dict[str, Any]:
    """
    Get specific content by type
    """
    try:
        content = db.query(ContentManagement).filter(
            ContentManagement.content_type == content_type
        ).first()
        
        if not content:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Content of type '{content_type}' not found",
            )
        
        return content.content_data
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error retrieving content: {str(e)}",
        )


@router.post("/content/{content_type}")
async def update_content(
    content_type: str,
    data: Dict[str, Any],
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> Dict[str, Any]:
    """
    Update or create content of a specific type
    Only accessible to admins
    """
    # Verify admin access
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only admins can manage content",
        )
    
    try:
        # Find existing content or create new
        content = db.query(ContentManagement).filter(
            ContentManagement.content_type == content_type
        ).first()
        
        if content:
            content.content_data = data
            content.updated_at = datetime.utcnow()
        else:
            content = ContentManagement(
                content_type=content_type,
                content_data=data,
            )
            db.add(content)
        
        db.commit()
        db.refresh(content)
        
        return {
            "message": f"Content '{content_type}' updated successfully",
            "data": content.content_data,
        }
    except Exception as e:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error updating content: {str(e)}",
        )


@router.delete("/content/{content_type}")
async def delete_content(
    content_type: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> Dict[str, str]:
    """
    Delete content of a specific type
    Only accessible to admins
    """
    # Verify admin access
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only admins can manage content",
        )
    
    try:
        content = db.query(ContentManagement).filter(
            ContentManagement.content_type == content_type
        ).first()
        
        if not content:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Content of type '{content_type}' not found",
            )
        
        db.delete(content)
        db.commit()
        
        return {"message": f"Content '{content_type}' deleted successfully"}
    except HTTPException:
        raise
    except Exception as e:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error deleting content: {str(e)}",
        )
