"""
Blog Management Endpoints
Handles CRUD operations for blog posts
"""

from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from app.database import get_db
from app.models import Blog, User
from app.api.v1.security import get_current_user
from typing import List, Dict, Any, Optional
from datetime import datetime
import uuid

router = APIRouter(
    prefix="/blogs",
    tags=["blogs"],
)


# Pydantic schemas for request/response
class BlogCreate(Dict[str, Any]):
    """Blog creation schema"""
    pass


class BlogUpdate(Dict[str, Any]):
    """Blog update schema"""
    pass


class BlogResponse(Dict[str, Any]):
    """Blog response schema"""
    pass


@router.get("")
async def get_blogs(
    db: Session = Depends(get_db),
    limit: int = Query(100, ge=1, le=1000),
    offset: int = Query(0, ge=0),
    category: Optional[str] = None,
    published_only: bool = True,
) -> List[Dict[str, Any]]:
    """
    Get all blog posts
    """
    try:
        query = db.query(Blog)
        
        # Filter by published status
        if published_only:
            query = query.filter(Blog.is_published == True)
        
        # Filter by category if provided
        if category:
            query = query.filter(Blog.category == category)
        
        # Get total count
        total = query.count()
        
        # Sort by newest first and apply pagination
        blogs = query.order_by(Blog.created_at.desc()).offset(offset).limit(limit).all()
        
        return [
            {
                "id": str(blog.id),
                "title": blog.title,
                "description": blog.description,
                "content": blog.content,
                "category": blog.category,
                "author": blog.author,
                "read_time": blog.read_time,
                "views_count": blog.views_count,
                "is_published": blog.is_published,
                "tags": blog.tags,
                "featured_image_url": blog.featured_image_url,
                "slug": blog.slug,
                "created_at": blog.created_at.isoformat(),
                "updated_at": blog.updated_at.isoformat(),
            }
            for blog in blogs
        ]
    except Exception as e:
        print(f"Error fetching blogs: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error fetching blogs: {str(e)}",
        )


@router.get("/{blog_id}")
async def get_blog(
    blog_id: str,
    db: Session = Depends(get_db),
) -> Dict[str, Any]:
    """
    Get a specific blog post by ID
    """
    try:
        blog = db.query(Blog).filter(Blog.id == blog_id).first()
        
        if not blog:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Blog post not found",
            )
        
        # Increment view count
        blog.views_count += 1
        db.commit()
        
        return {
            "id": str(blog.id),
            "title": blog.title,
            "description": blog.description,
            "content": blog.content,
            "category": blog.category,
            "author": blog.author,
            "read_time": blog.read_time,
            "views_count": blog.views_count,
            "is_published": blog.is_published,
            "tags": blog.tags,
            "featured_image_url": blog.featured_image_url,
            "slug": blog.slug,
            "created_at": blog.created_at.isoformat(),
            "updated_at": blog.updated_at.isoformat(),
        }
    except HTTPException:
        raise
    except Exception as e:
        print(f"Error fetching blog: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error fetching blog: {str(e)}",
        )


@router.post("")
async def create_blog(
    blog_data: Dict[str, Any],
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> Dict[str, Any]:
    """
    Create a new blog post (admin only)
    """
    # Verify admin access
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only admins can create blog posts",
        )
    
    # Validate required fields
    required_fields = ["title", "content", "category", "author"]
    for field in required_fields:
        if field not in blog_data or not str(blog_data[field]).strip():
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Missing required field: {field}",
            )
    
    try:
        # Generate slug from title if not provided
        slug = blog_data.get("slug")
        if not slug:
            slug = blog_data["title"].lower().replace(" ", "-").replace("_", "-")
            # Remove special characters except hyphens
            slug = "".join(c if c.isalnum() or c == "-" else "" for c in slug)
        
        # Create new blog
        new_blog = Blog(
            id=uuid.uuid4(),
            title=blog_data["title"],
            description=blog_data.get("description", ""),
            content=blog_data["content"],
            category=blog_data["category"],
            author=blog_data.get("author", "Houserite Team"),
            read_time=blog_data.get("read_time", 5),
            is_published=blog_data.get("is_published", True),
            tags=blog_data.get("tags", []),
            featured_image_url=blog_data.get("featured_image_url"),
            slug=slug,
        )
        
        db.add(new_blog)
        db.commit()
        db.refresh(new_blog)
        
        return {
            "id": str(new_blog.id),
            "title": new_blog.title,
            "description": new_blog.description,
            "content": new_blog.content,
            "category": new_blog.category,
            "author": new_blog.author,
            "read_time": new_blog.read_time,
            "views_count": new_blog.views_count,
            "is_published": new_blog.is_published,
            "tags": new_blog.tags,
            "featured_image_url": new_blog.featured_image_url,
            "slug": new_blog.slug,
            "created_at": new_blog.created_at.isoformat(),
            "updated_at": new_blog.updated_at.isoformat(),
        }
    except HTTPException:
        raise
    except Exception as e:
        db.rollback()
        print(f"Error creating blog: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error creating blog: {str(e)}",
        )


@router.put("/{blog_id}")
async def update_blog(
    blog_id: str,
    blog_data: Dict[str, Any],
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> Dict[str, Any]:
    """
    Update a blog post (admin only)
    """
    # Verify admin access
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only admins can update blog posts",
        )
    
    try:
        blog = db.query(Blog).filter(Blog.id == blog_id).first()
        
        if not blog:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Blog post not found",
            )
        
        # Update fields if provided
        if "title" in blog_data and blog_data["title"].strip():
            blog.title = blog_data["title"]
        
        if "description" in blog_data:
            blog.description = blog_data["description"]
        
        if "content" in blog_data and blog_data["content"].strip():
            blog.content = blog_data["content"]
        
        if "category" in blog_data and blog_data["category"].strip():
            blog.category = blog_data["category"]
        
        if "author" in blog_data and blog_data["author"].strip():
            blog.author = blog_data["author"]
        
        if "read_time" in blog_data:
            blog.read_time = blog_data["read_time"]
        
        if "is_published" in blog_data:
            blog.is_published = blog_data["is_published"]
        
        if "tags" in blog_data:
            blog.tags = blog_data["tags"]
        
        if "featured_image_url" in blog_data:
            blog.featured_image_url = blog_data["featured_image_url"]
        
        if "slug" in blog_data and blog_data["slug"].strip():
            blog.slug = blog_data["slug"]
        
        blog.updated_at = datetime.utcnow()
        db.commit()
        db.refresh(blog)
        
        return {
            "id": str(blog.id),
            "title": blog.title,
            "description": blog.description,
            "content": blog.content,
            "category": blog.category,
            "author": blog.author,
            "read_time": blog.read_time,
            "views_count": blog.views_count,
            "is_published": blog.is_published,
            "tags": blog.tags,
            "featured_image_url": blog.featured_image_url,
            "slug": blog.slug,
            "created_at": blog.created_at.isoformat(),
            "updated_at": blog.updated_at.isoformat(),
        }
    except HTTPException:
        raise
    except Exception as e:
        db.rollback()
        print(f"Error updating blog: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error updating blog: {str(e)}",
        )


@router.delete("/{blog_id}")
async def delete_blog(
    blog_id: str,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> Dict[str, str]:
    """
    Delete a blog post (admin only)
    """
    # Verify admin access
    if not current_user.is_admin:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only admins can delete blog posts",
        )
    
    try:
        from app.models import Comment
        
        blog = db.query(Blog).filter(Blog.id == blog_id).first()
        
        if not blog:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Blog post not found",
            )
        
        # Delete all related comments first (to handle foreign key constraint)
        db.query(Comment).filter(Comment.blog_id == blog_id).delete()
        
        # Now delete the blog
        db.delete(blog)
        db.commit()
        
        return {"message": "Blog post deleted successfully"}
    except HTTPException:
        raise
    except Exception as e:
        db.rollback()
        print(f"Error deleting blog: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error deleting blog: {str(e)}",
        )


@router.get("/by-category/{category}")
async def get_blogs_by_category(
    category: str,
    db: Session = Depends(get_db),
    limit: int = Query(10, ge=1, le=100),
) -> List[Dict[str, Any]]:
    """
    Get blog posts by category
    """
    try:
        blogs = db.query(Blog).filter(
            Blog.category == category,
            Blog.is_published == True,
        ).order_by(Blog.created_at.desc()).limit(limit).all()
        
        return [
            {
                "id": str(blog.id),
                "title": blog.title,
                "description": blog.description,
                "content": blog.content,
                "category": blog.category,
                "author": blog.author,
                "read_time": blog.read_time,
                "views_count": blog.views_count,
                "is_published": blog.is_published,
                "tags": blog.tags,
                "featured_image_url": blog.featured_image_url,
                "slug": blog.slug,
                "created_at": blog.created_at.isoformat(),
                "updated_at": blog.updated_at.isoformat(),
            }
            for blog in blogs
        ]
    except Exception as e:
        print(f"Error fetching blogs by category: {e}")
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error fetching blogs: {str(e)}",
        )
