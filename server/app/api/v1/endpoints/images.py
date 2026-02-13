from fastapi import APIRouter, UploadFile, File, HTTPException, Request
from fastapi.responses import FileResponse
import os
import uuid
from pathlib import Path
from datetime import datetime

router = APIRouter(prefix="/images", tags=["images"])

# Create uploads directory if it doesn't exist
UPLOAD_DIR = Path("uploads/property_images")
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)

# Allowed file extensions
ALLOWED_EXTENSIONS = {'.jpg', '.jpeg', '.png', '.gif', '.webp'}
MAX_FILE_SIZE = 5 * 1024 * 1024  # 5MB

# Get API base URL from environment or use Cloud Run detection
API_BASE_URL = os.getenv("API_BASE_URL", "https://houserite-app1-main-195491650631.europe-west4.run.app")


@router.post("/upload")
async def upload_image(file: UploadFile = File(...), request: Request = None):
    """Upload a property image and return the URL"""
    try:
        # Validate file extension
        file_ext = Path(file.filename).suffix.lower()
        if file_ext not in ALLOWED_EXTENSIONS:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid file type. Allowed: {', '.join(ALLOWED_EXTENSIONS)}"
            )
        
        # Read file content
        content = await file.read()
        
        # Validate file size
        if len(content) > MAX_FILE_SIZE:
            raise HTTPException(
                status_code=400,
                detail=f"File too large. Maximum size: {MAX_FILE_SIZE / 1024 / 1024}MB"
            )
        
        # Generate unique filename
        timestamp = datetime.utcnow().strftime("%Y%m%d_%H%M%S")
        unique_id = str(uuid.uuid4())[:8]
        new_filename = f"{timestamp}_{unique_id}{file_ext}"
        
        # Save file
        file_path = UPLOAD_DIR / new_filename
        with open(file_path, "wb") as f:
            f.write(content)
        
        # Build full URL for the image
        # Priority: Environment variable > Request headers > Fallback
        if "x-forwarded-host" in request.headers if request else False:
            # Cloud Run or behind reverse proxy
            scheme = request.headers.get("x-forwarded-proto", "https")
            host = request.headers.get("x-forwarded-host")
            base_url = f"{scheme}://{host}"
        elif request:
            # Regular request
            base_url = f"{request.url.scheme}://{request.url.netloc}"
        else:
            # Fallback to environment variable
            base_url = API_BASE_URL
        
        image_url = f"{base_url}/api/v1/images/serve/{new_filename}"
        
        print(f"✅ Image uploaded: {new_filename}")
        print(f"📸 Image URL: {image_url}")
        
        return {"url": image_url, "filename": new_filename}
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"❌ Error uploading image: {e}")
        raise HTTPException(status_code=500, detail=f"Error uploading image: {str(e)}")
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"❌ Error uploading image: {e}")
        raise HTTPException(status_code=500, detail=f"Error uploading image: {str(e)}")


@router.get("/serve/{filename}")
async def serve_image(filename: str):
    """Serve an uploaded image"""
    try:
        # Security: validate filename to prevent directory traversal
        if ".." in filename or "/" in filename:
            raise HTTPException(status_code=400, detail="Invalid filename")
        
        file_path = UPLOAD_DIR / filename
        
        if not file_path.exists():
            raise HTTPException(status_code=404, detail="Image not found")
        
        return FileResponse(
            file_path,
            media_type="image/jpeg",
            headers={"Cache-Control": "public, max-age=86400"}  # Cache for 24 hours
        )
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"❌ Error serving image: {e}")
        raise HTTPException(status_code=500, detail="Error serving image")


@router.delete("/delete/{filename}")
async def delete_image(filename: str):
    """Delete an uploaded image"""
    try:
        # Security: validate filename
        if ".." in filename or "/" in filename:
            raise HTTPException(status_code=400, detail="Invalid filename")
        
        file_path = UPLOAD_DIR / filename
        
        if not file_path.exists():
            raise HTTPException(status_code=404, detail="Image not found")
        
        os.remove(file_path)
        
        print(f"✅ Image deleted: {filename}")
        
        return {"message": "Image deleted successfully"}
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"❌ Error deleting image: {e}")
        raise HTTPException(status_code=500, detail="Error deleting image")
