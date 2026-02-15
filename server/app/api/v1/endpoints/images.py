from fastapi import APIRouter, UploadFile, File, HTTPException, Request
from fastapi.responses import StreamingResponse
import os
import uuid
from pathlib import Path
from datetime import datetime
from io import BytesIO
from google.cloud import storage

router = APIRouter(prefix="/images", tags=["images"])

# Cloud Storage setup
try:
    storage_client = storage.Client()
    BUCKET_NAME = os.getenv("GCS_BUCKET_NAME", "houserite-property-images")
    bucket = storage_client.bucket(BUCKET_NAME)
    USE_CLOUD_STORAGE = True
except Exception as e:
    print(f"⚠️  Cloud Storage initialization failed: {e}")
    print("⚠️  Falling back to local storage")
    USE_CLOUD_STORAGE = False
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
        
        if USE_CLOUD_STORAGE:
            # Upload to Google Cloud Storage
            blob = bucket.blob(f"property_images/{new_filename}")
            blob.upload_from_string(content, content_type=file.content_type)
            blob.make_public()
            image_url = blob.public_url
            print(f"✅ Image uploaded to GCS: {new_filename}")
        else:
            # Save to local filesystem (fallback)
            file_path = UPLOAD_DIR / new_filename
            with open(file_path, "wb") as f:
                f.write(content)
            
            # Build full URL for the image
            if "x-forwarded-host" in request.headers if request else False:
                scheme = request.headers.get("x-forwarded-proto", "https")
                host = request.headers.get("x-forwarded-host")
                base_url = f"{scheme}://{host}"
            elif request:
                base_url = f"{request.url.scheme}://{request.url.netloc}"
            else:
                base_url = API_BASE_URL
            
            image_url = f"{base_url}/api/v1/images/serve/{new_filename}"
            print(f"✅ Image uploaded to local storage: {new_filename}")
        
        print(f"📸 Image URL: {image_url}")
        return {"url": image_url, "filename": new_filename}
    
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
        
        if USE_CLOUD_STORAGE:
            # Serve from Cloud Storage
            blob = bucket.blob(f"property_images/{filename}")
            if not blob.exists():
                raise HTTPException(status_code=404, detail="Image not found")
            
            image_data = blob.download_as_bytes()
            return StreamingResponse(
                BytesIO(image_data),
                media_type="image/jpeg",
                headers={"Cache-Control": "public, max-age=86400"}
            )
        else:
            # Serve from local filesystem
            from fastapi.responses import FileResponse
            file_path = UPLOAD_DIR / filename
            if not file_path.exists():
                raise HTTPException(status_code=404, detail="Image not found")
            
            return FileResponse(
                file_path,
                media_type="image/jpeg",
                headers={"Cache-Control": "public, max-age=86400"}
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
        
        if USE_CLOUD_STORAGE:
            blob = bucket.blob(f"property_images/{filename}")
            blob.delete()
            return {"message": "Image deleted successfully"}
        else:
            file_path = UPLOAD_DIR / filename
            if file_path.exists():
                file_path.unlink()
                return {"message": "Image deleted successfully"}
            else:
                raise HTTPException(status_code=404, detail="Image not found")
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"❌ Error deleting image: {e}")
        raise HTTPException(status_code=500, detail="Error deleting image")
        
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
