from fastapi import FastAPI, Depends
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import HTMLResponse, RedirectResponse
from app.database import engine, get_db
from app import models
from app.api.v1.endpoints import auth, properties, images, users, careers, notifications, conversations, admin_conversations, admin_content, blogs, newsletter
from pathlib import Path
from sqlalchemy.orm import Session
import logging

logger = logging.getLogger(__name__)

app = FastAPI(title="Houserite API", version="1.0.0")

# Flag to track if tables have been created
_tables_created = False

# CORS middleware - MUST be added before routes (for Flutter web app)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allow all origins
    allow_credentials=True,
    allow_methods=["*"],  # Allow all methods including OPTIONS
    allow_headers=["*"],  # Allow all headers
    expose_headers=["*"],  # Expose all headers to client
    max_age=600,  # Cache preflight for 10 minutes
)

@app.on_event("startup")
async def startup_event():
    """Initialize database tables on first startup"""
    global _tables_created
    if not _tables_created:
        try:
            models.Base.metadata.create_all(bind=engine)
            _tables_created = True
            logger.info("Database tables created successfully")
        except Exception as e:
            logger.error(f"Failed to create database tables on startup: {e}")
            # Log but don't crash - tables might already exist or connection might be transient
            # App will continue and retry on next startup event

# Include routers
app.include_router(auth.router, prefix="/api/v1/auth", tags=["Authentication"])
app.include_router(notifications.router, prefix="/api/v1")
app.include_router(properties.router, prefix="/api/v1")
app.include_router(users.router, prefix="/api/v1")
app.include_router(careers.router, prefix="/api/v1")
app.include_router(images.router, prefix="/api/v1")
app.include_router(conversations.router, prefix="/api/v1")
app.include_router(admin_conversations.router, prefix="/api/v1")
app.include_router(admin_content.router)
app.include_router(blogs.router, prefix="/api/v1")
app.include_router(newsletter.router, prefix="/api/v1")

# Mount static files directory for serving images
uploads_dir = Path("uploads/property_images")
uploads_dir.mkdir(parents=True, exist_ok=True)
app.mount("/uploads", StaticFiles(directory="uploads"), name="uploads")

@app.get("/")
def read_root():
    return {"message": "Houserite API is running", "version": "1.0.0"}

@app.get("/health")
def health_check():
    return {"status": "healthy"}


# Redirect endpoints for sharing
@app.get("/jobs/{job_id}")
async def redirect_job(job_id: str, db: Session = Depends(get_db)):
    """Redirect job link with fallback HTML page"""
    career = db.query(models.Career).filter(
        models.Career.id == job_id,
        models.Career.type == 'job'
    ).first()
    
    if not career:
        return HTMLResponse(
            f"""
            <html>
                <head>
                    <title>Job Not Found - Houserite</title>
                    <meta name="viewport" content="width=device-width, initial-scale=1">
                    <style>
                        body {{ font-family: Arial, sans-serif; display: flex; justify-content: center; align-items: center; height: 100vh; margin: 0; background: #f5f5f5; }}
                        .container {{ text-align: center; background: white; padding: 40px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }}
                        h1 {{ color: #333; }}
                        p {{ color: #666; }}
                        a {{ display: inline-block; margin-top: 20px; padding: 10px 20px; background: #1976d2; color: white; text-decoration: none; border-radius: 5px; }}
                        a:hover {{ background: #1565c0; }}
                    </style>
                </head>
                <body>
                    <div class="container">
                        <h1>Job Posting Not Found</h1>
                        <p>The job you're looking for is no longer available.</p>
                        <a href="https://houserite.ng/careers">View All Jobs</a>
                    </div>
                </body>
            </html>
            """,
            status_code=404
        )
    
    # Return HTML page with job details and app link
    return HTMLResponse(f"""
        <html>
            <head>
                <title>{career.title} - Houserite</title>
                <meta name="viewport" content="width=device-width, initial-scale=1">
                <meta property="og:title" content="{career.title}">
                <meta property="og:description" content="{career.description[:150] if career.description else 'Job opportunity at Houserite'}">
                <meta property="og:type" content="website">
                <style>
                    body {{ font-family: Arial, sans-serif; margin: 0; padding: 20px; background: #f5f5f5; }}
                    .container {{ max-width: 600px; margin: 0 auto; background: white; padding: 30px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }}
                    h1 {{ color: #1976d2; margin-top: 0; }}
                    .detail {{ margin: 15px 0; padding: 10px; background: #f9f9f9; border-left: 4px solid #1976d2; }}
                    .detail-label {{ font-weight: bold; color: #333; }}
                    .detail-value {{ color: #666; }}
                    .description {{ margin: 20px 0; line-height: 1.6; }}
                    .buttons {{ display: flex; gap: 10px; margin-top: 30px; }}
                    a {{ flex: 1; padding: 12px; text-align: center; text-decoration: none; border-radius: 5px; font-weight: bold; }}
                    .btn-app {{ background: #1976d2; color: white; }}
                    .btn-app:hover {{ background: #1565c0; }}
                    .btn-web {{ background: #f0f0f0; color: #333; border: 1px solid #ddd; }}
                    .btn-web:hover {{ background: #e0e0e0; }}
                </style>
                <script>
                    // Try to open app with deep link
                    window.addEventListener('load', function() {{
                        setTimeout(function() {{
                            window.location.href = 'houserite://jobs/{job_id}';
                        }}, 500);
                    }});
                </script>
            </head>
            <body>
                <div class="container">
                    <h1>{career.title}</h1>
                    
                    <div class="detail">
                        <span class="detail-label">📍 Location:</span>
                        <span class="detail-value">{career.location or 'TBA'}</span>
                    </div>
                    
                    <div class="detail">
                        <span class="detail-label">⏰ Type:</span>
                        <span class="detail-value">{career.job_type or 'Full-time'}</span>
                    </div>
                    
                    {f'<div class="detail"><span class="detail-label">💰 Salary:</span><span class="detail-value">{career.salary_range}</span></div>' if career.salary_range else ''}
                    
                    <div class="description">
                        <p><strong>Description:</strong></p>
                        <p>{career.description or 'No description available'}</p>
                    </div>
                    
                    <div class="buttons">
                        <a href="houserite://jobs/{job_id}" class="btn-app">Open in App</a>
                        <a href="https://houserite.ng/careers" class="btn-web">View All Jobs</a>
                    </div>
                </div>
            </body>
        </html>
    """)


@app.get("/internships/{internship_id}")
async def redirect_internship(internship_id: str, db: Session = Depends(get_db)):
    """Redirect internship link with fallback HTML page"""
    career = db.query(models.Career).filter(
        models.Career.id == internship_id,
        models.Career.type == 'internship'
    ).first()
    
    if not career:
        return HTMLResponse(
            f"""
            <html>
                <head>
                    <title>Internship Not Found - Houserite</title>
                    <meta name="viewport" content="width=device-width, initial-scale=1">
                    <style>
                        body {{ font-family: Arial, sans-serif; display: flex; justify-content: center; align-items: center; height: 100vh; margin: 0; background: #f5f5f5; }}
                        .container {{ text-align: center; background: white; padding: 40px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }}
                        h1 {{ color: #333; }}
                        p {{ color: #666; }}
                        a {{ display: inline-block; margin-top: 20px; padding: 10px 20px; background: #1976d2; color: white; text-decoration: none; border-radius: 5px; }}
                        a:hover {{ background: #1565c0; }}
                    </style>
                </head>
                <body>
                    <div class="container">
                        <h1>Internship Program Not Found</h1>
                        <p>The internship you're looking for is no longer available.</p>
                        <a href="https://houserite.ng/internships">View All Internships</a>
                    </div>
                </body>
            </html>
            """,
            status_code=404
        )
    
    # Return HTML page with internship details and app link
    return HTMLResponse(f"""
        <html>
            <head>
                <title>{career.title} - Houserite Internship</title>
                <meta name="viewport" content="width=device-width, initial-scale=1">
                <meta property="og:title" content="{career.title}">
                <meta property="og:description" content="{career.description[:150] if career.description else 'Internship opportunity at Houserite'}">
                <meta property="og:type" content="website">
                <style>
                    body {{ font-family: Arial, sans-serif; margin: 0; padding: 20px; background: #f5f5f5; }}
                    .container {{ max-width: 600px; margin: 0 auto; background: white; padding: 30px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }}
                    h1 {{ color: #1976d2; margin-top: 0; }}
                    .detail {{ margin: 15px 0; padding: 10px; background: #f9f9f9; border-left: 4px solid #1976d2; }}
                    .detail-label {{ font-weight: bold; color: #333; }}
                    .detail-value {{ color: #666; }}
                    .description {{ margin: 20px 0; line-height: 1.6; }}
                    .buttons {{ display: flex; gap: 10px; margin-top: 30px; }}
                    a {{ flex: 1; padding: 12px; text-align: center; text-decoration: none; border-radius: 5px; font-weight: bold; }}
                    .btn-app {{ background: #1976d2; color: white; }}
                    .btn-app:hover {{ background: #1565c0; }}
                    .btn-web {{ background: #f0f0f0; color: #333; border: 1px solid #ddd; }}
                    .btn-web:hover {{ background: #e0e0e0; }}
                </style>
                <script>
                    // Try to open app with deep link
                    window.addEventListener('load', function() {{
                        setTimeout(function() {{
                            window.location.href = 'houserite://internships/{internship_id}';
                        }}, 500);
                    }});
                </script>
            </head>
            <body>
                <div class="container">
                    <h1>{career.title}</h1>
                    
                    <div class="detail">
                        <span class="detail-label">📍 Location:</span>
                        <span class="detail-value">{career.location or 'TBA'}</span>
                    </div>
                    
                    <div class="detail">
                        <span class="detail-label">⏱️ Duration:</span>
                        <span class="detail-value">{career.duration or 'TBA'}</span>
                    </div>
                    
                    {f'<div class="detail"><span class="detail-label">💰 Stipend:</span><span class="detail-value">{career.stipend}</span></div>' if career.stipend else ''}
                    
                    <div class="description">
                        <p><strong>Description:</strong></p>
                        <p>{career.description or 'No description available'}</p>
                    </div>
                    
                    <div class="buttons">
                        <a href="houserite://internships/{internship_id}" class="btn-app">Open in App</a>
                        <a href="https://houserite.ng/internships" class="btn-web">View All</a>
                    </div>
                </body>
            </html>
    """)
