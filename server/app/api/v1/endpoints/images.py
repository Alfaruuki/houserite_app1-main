from fastapi import APIRouter, UploadFile, File, HTTPException, Request
from fastapi.responses import StreamingResponse, FileResponse
import os
import uuid
from pathlib import Path
from datetime import datetime
from io import BytesIO
import httpx

router = APIRouter(prefix="/images", tags=["images"])

# Cloud Storage setup (optional)
try:
    from google.cloud import storage
    storage_client = storage.Client()
    BUCKET_NAME = os.getenv("GCS_BUCKET_NAME", "houserite-property-images")
    bucket = storage_client.bucket(BUCKET_NAME)
    USE_CLOUD_STORAGE = True
    print("✅ Cloud Storage is available")
except Exception as e:
    print(f"⚠️  Cloud Storage not available: {e}")
    USE_CLOUD_STORAGE = False

# Local fallback
UPLOAD_DIR = Path("uploads/property_images")
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)

# Allowed file extensions
ALLOWED_EXTENSIONS = {'.jpg', '.jpeg', '.png', '.gif', '.webp'}
MAX_FILE_SIZE = 5 * 1024 * 1024  # 5MB

# Get API base URL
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
            try:
                # Upload to Google Cloud Storage
                blob = bucket.blob(f"property_images/{new_filename}")
                blob.upload_from_string(content, content_type=file.content_type or "image/jpeg")
                blob.make_public()
                image_url = blob.public_url
                print(f"✅ Image uploaded to GCS: {new_filename}")
            except Exception as gcs_error:
                print(f"⚠️  GCS upload failed, falling back to local: {gcs_error}")
                # Fallback to local storage
                file_path = UPLOAD_DIR / new_filename
                with open(file_path, "wb") as f:
                    f.write(content)
                
                # Build URL
                if "x-forwarded-host" in request.headers if request else False:
                    scheme = request.headers.get("x-forwarded-proto", "https")
                    host = request.headers.get("x-forwarded-host")
                    base_url = f"{scheme}://{host}"
                elif request:
                    base_url = f"{request.url.scheme}://{request.url.netloc}"
                else:
                    base_url = API_BASE_URL
                
                image_url = f"{base_url}/api/v1/images/serve/{new_filename}"
                print(f"✅ Image saved to local storage: {new_filename}")
        else:
            # Save to local filesystem
            file_path = UPLOAD_DIR / new_filename
            with open(file_path, "wb") as f:
                f.write(content)
            
            # Build URL
            if "x-forwarded-host" in request.headers if request else False:
                scheme = request.headers.get("x-forwarded-proto", "https")
                host = request.headers.get("x-forwarded-host")
                base_url = f"{scheme}://{host}"
            elif request:
                base_url = f"{request.url.scheme}://{request.url.netloc}"
            else:
                base_url = API_BASE_URL
            
            image_url = f"{base_url}/api/v1/images/serve/{new_filename}"
            print(f"✅ Image saved to local storage: {new_filename}")
        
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
        # Security: validate filename
        if ".." in filename or "/" in filename:
            raise HTTPException(status_code=400, detail="Invalid filename")
        
        if USE_CLOUD_STORAGE:
            try:
                # Try to serve from Cloud Storage
                blob = bucket.blob(f"property_images/{filename}")
                if not blob.exists():
                    raise HTTPException(status_code=404, detail="Image not found in Cloud Storage")
                
                image_data = blob.download_as_bytes()
                return StreamingResponse(
                    BytesIO(image_data),
                    media_type="image/jpeg",
                    headers={"Cache-Control": "public, max-age=86400"}
                )
            except HTTPException:
                raise
            except Exception as gcs_error:
                print(f"⚠️  GCS serve failed: {gcs_error}, falling back to local storage")
                # Fallback to local if GCS fails
                file_path = UPLOAD_DIR / filename
                if file_path.exists():
                    return FileResponse(
                        file_path,
                        media_type="image/jpeg",
                        headers={"Cache-Control": "public, max-age=86400"}
                    )
                raise HTTPException(status_code=404, detail="Image not found")
        else:
            # Serve from local filesystem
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
            try:
                blob = bucket.blob(f"property_images/{filename}")
                blob.delete()
                return {"message": "Image deleted successfully"}
            except Exception as gcs_error:
                print(f"⚠️  GCS delete failed: {gcs_error}, trying local storage")
                # Fallback to local
                file_path = UPLOAD_DIR / filename
                if file_path.exists():
                    file_path.unlink()
                    return {"message": "Image deleted successfully"}
                raise HTTPException(status_code=404, detail="Image not found")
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
