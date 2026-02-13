# Local Development Setup Guide

This guide explains how to run your Houserite app locally without Cloud Run.

## Prerequisites

- **Python 3.11+** installed
- **Flutter** installed (for mobile/web development)
- **PostgreSQL** running locally (or remote database access)
- **Git** installed

## Backend Setup (FastAPI Server)

### 1. Navigate to server directory
```bash
cd server
```

### 2. Create virtual environment
```bash
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate
```

### 3. Install dependencies
```bash
pip install -r requirements.txt
```

### 4. Configure environment variables
Your `.env` file is already set up for localhost:
```bash
DATABASE_URL=postgresql://postgres:Awesomeen000@localhost:5433/houseriteapp
SECRET_KEY=your-secret-key-here-change-in-production
```

**Make sure your PostgreSQL is running on `localhost:5433`**

### 5. Run the FastAPI server
```bash
uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
```

The API will be available at: **http://localhost:8000**
- API Documentation: http://localhost:8000/docs (Swagger UI)
- Health check: http://localhost:8000/health
- API v1 routes available at: `/api/v1/*`

---

## Frontend Setup (Flutter App)

### 1. Navigate to client directory
```bash
cd client
```

### 2. Get dependencies
```bash
flutter pub get
```

### 3. Run the app
**For Web:**
```bash
flutter run -d web
```

**For Android:**
```bash
flutter run -d android
```

**For iOS:**
```bash
flutter run -d ios
```

---

## Configuration Notes

### API Endpoints
- Your Flutter app uses **Supabase** directly for most operations
- Backend API calls (if any) should point to: `http://localhost:8000/api/v1`
- No hardcoded production URLs needed for development

### Database
- Make sure PostgreSQL is running on the configured host/port
- If using a different port, update `server/.env`

### Supabase
- The app already has Supabase keys configured in `lib/main.dart`
- No changes needed for local development

---

## Removed Cloud Run Files

The following files are no longer needed for local development:

- ❌ `cloudbuild.yaml` - Google Cloud build config
- ❌ `deploy.sh` - Cloud Run deployment script
- ❌ `.env.cloud` - Production environment variables

**To deploy to Cloud Run in the future:**
- You can restore `cloudbuild.yaml` and `deploy.sh` from git history
- Create a new `.env.cloud` with production variables

---

## Quick Start Commands

```bash
# Terminal 1: Start backend
cd server
source venv/bin/activate
uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload

# Terminal 2: Start Flutter app
cd client
flutter run -d web
```

That's it! Your app should now be running locally.
