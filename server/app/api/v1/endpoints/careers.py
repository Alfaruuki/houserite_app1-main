from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List, Optional
from uuid import uuid4
from datetime import datetime

from app import models, schemas
from app.database import get_db
from app.api.v1.security import get_current_user

router = APIRouter()

# Get all job listings
@router.get("/careers/jobs")
async def get_jobs(
    db: Session = Depends(get_db),
    skip: int = 0,
    limit: int = 20,
):
    """Get all job listings"""
    jobs = db.query(models.Career).filter(
        models.Career.type == 'job'
    ).offset(skip).limit(limit).all()
    return jobs


# Get all internship listings
@router.get("/careers/internships")
async def get_internships(
    db: Session = Depends(get_db),
    skip: int = 0,
    limit: int = 20,
):
    """Get all internship listings"""
    internships = db.query(models.Career).filter(
        models.Career.type == 'internship'
    ).offset(skip).limit(limit).all()
    return internships


# Get single career listing
@router.get("/careers/{career_id}")
async def get_career(
    career_id: str,
    db: Session = Depends(get_db),
):
    """Get a single career listing"""
    career = db.query(models.Career).filter(models.Career.id == career_id).first()
    if not career:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Career listing not found"
        )
    return career


# Create job listing (admin only)
@router.post("/careers/jobs")
async def create_job(
    job_data: dict,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    """Create a new job listing - Admin only"""
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only admins can create job listings"
        )
    
    career = models.Career(
        id=str(uuid4()),
        type='job',
        title=job_data.get('title'),
        description=job_data.get('description'),
        requirements=job_data.get('requirements'),
        location=job_data.get('location'),
        salary_range=job_data.get('salary_range'),
        job_type=job_data.get('job_type'),
        created_at=datetime.utcnow(),
        updated_at=datetime.utcnow(),
    )
    
    db.add(career)
    db.commit()
    db.refresh(career)
    return career


# Create internship listing (admin only)
@router.post("/careers/internships")
async def create_internship(
    internship_data: dict,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    """Create a new internship listing - Admin only"""
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only admins can create internship listings"
        )
    
    career = models.Career(
        id=str(uuid4()),
        type='internship',
        title=internship_data.get('title'),
        description=internship_data.get('description'),
        requirements=internship_data.get('requirements'),
        location=internship_data.get('location'),
        duration=internship_data.get('duration'),
        stipend=internship_data.get('stipend'),
        created_at=datetime.utcnow(),
        updated_at=datetime.utcnow(),
    )
    
    db.add(career)
    db.commit()
    db.refresh(career)
    return career


# Update career listing (admin only)
@router.put("/careers/{career_id}")
async def update_career(
    career_id: str,
    update_data: dict,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    """Update a career listing - Admin only"""
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only admins can update career listings"
        )
    
    career = db.query(models.Career).filter(models.Career.id == career_id).first()
    if not career:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Career listing not found"
        )
    
    for key, value in update_data.items():
        if hasattr(career, key) and key not in ['id', 'created_at']:
            setattr(career, key, value)
    
    career.updated_at = datetime.utcnow()
    db.commit()
    db.refresh(career)
    return career


# Delete career listing (admin only)
@router.delete("/careers/{career_id}")
async def delete_career(
    career_id: str,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(get_current_user),
):
    """Delete a career listing - Admin only"""
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only admins can delete career listings"
        )
    
    career = db.query(models.Career).filter(models.Career.id == career_id).first()
    if not career:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Career listing not found"
        )
    
    db.delete(career)
    db.commit()
    return {"message": "Career listing deleted successfully"}
