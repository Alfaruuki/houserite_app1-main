# Quick Start: Deploy to Google Cloud Run

## 1️⃣ Prerequisites (5 minutes)

```bash
# Install Google Cloud SDK
# macOS:
brew install --cask google-cloud-sdk

# Or download from: https://cloud.google.com/sdk/docs/install

# Authenticate
gcloud auth login
gcloud auth application-default login
```

## 2️⃣ Set Up GCP Project (10 minutes)

```bash
# Replace with your actual project ID
export PROJECT_ID="my-project-id"

gcloud config set project $PROJECT_ID

# Enable required APIs
gcloud services enable run.googleapis.com
gcloud services enable cloudbuild.googleapis.com
gcloud services enable containerregistry.googleapis.com
gcloud services enable sqladmin.googleapis.com
```

## 3️⃣ Set Up Database (10 minutes)

### Use Cloud SQL (Easiest):
```bash
# Create PostgreSQL instance
gcloud sql instances create houserite-db \
  --database-version=POSTGRES_15 \
  --tier=db-f1-micro \
  --region=us-central1 \
  --root-password

# Create database
gcloud sql databases create houseriteapp --instance=houserite-db

# Create user
gcloud sql users create postgres --instance=houserite-db --password
```

### Or Use External Database:
If you have an existing PostgreSQL database, just get the connection string.

## 4️⃣ Configure Environment (5 minutes)

```bash
# Copy example config
cp server/.env.cloud.example server/.env.cloud

# Edit with your actual values
nano server/.env.cloud
```

Example `.env.cloud`:
```
DATABASE_URL=postgresql://postgres:your_password@your_host:5432/houseriteapp
SECRET_KEY=your-secure-random-key-here
FIREBASE_PROJECT_ID=your-firebase-project
```

## 5️⃣ Deploy (3 minutes)

### Option A: Automatic Script (Easiest)
```bash
./deploy.sh
```

### Option B: Manual Steps
```bash
cd server

# Build Docker image
docker build -t gcr.io/$PROJECT_ID/houserite-api:latest .

# Push to Container Registry
docker push gcr.io/$PROJECT_ID/houserite-api:latest

# Deploy to Cloud Run
gcloud run deploy houserite-api \
  --image gcr.io/$PROJECT_ID/houserite-api:latest \
  --region us-central1 \
  --allow-unauthenticated \
  --memory 512Mi \
  --max-instances 100

cd ..
```

## 6️⃣ Verify Deployment (2 minutes)

```bash
# Get your service URL
gcloud run services describe houserite-api \
  --region=us-central1 \
  --format='value(status.url)'

# Test the API
curl YOUR_SERVICE_URL/docs

# View logs
gcloud run logs read houserite-api --region=us-central1 --limit 50
```

## 7️⃣ Update Flutter App (2 minutes)

Update your Flutter app to use the Cloud Run URL:

**File:** `client/lib/main.dart` (or wherever you configure the API base URL)

```dart
// Old (localhost):
// const String API_BASE_URL = 'http://localhost:8000';

// New (Cloud Run):
const String API_BASE_URL = 'https://houserite-api-xxxxx.run.app';
```

Or create a configuration file:
```dart
class Config {
  static const String baseUrl = 'https://houserite-api-xxxxx.run.app';
}
```

## ✅ You're Live!

Your API is now running on Cloud Run:
- **API URL:** `https://houserite-api-xxxxx.run.app`
- **API Docs:** `https://houserite-api-xxxxx.run.app/docs`
- **Cost:** ~$0.40 per million requests
- **Auto-scaling:** Yes (0 to 100 instances)

## 📊 Monitor & Manage

```bash
# View service details
gcloud run services describe houserite-api --region=us-central1

# Update memory/timeout
gcloud run services update houserite-api \
  --region=us-central1 \
  --memory 1Gi \
  --timeout 3600

# View metrics in console
# https://console.cloud.google.com/run/detail/us-central1/houserite-api

# Stream logs
gcloud run logs read houserite-api --region=us-central1 --follow
```

## 🔒 Security Tips

1. **Change ALLOWED_ORIGINS** in `.env.cloud`:
   ```
   ALLOWED_ORIGINS=https://yourdomain.com
   ```

2. **Store secrets** in Google Secret Manager:
   ```bash
   gcloud secrets create DATABASE_URL --data-file=- <<< "postgresql://..."
   ```

3. **Enable authentication** if needed:
   ```bash
   gcloud run deploy houserite-api \
     --no-allow-unauthenticated
   ```

## ❓ Troubleshooting

**API returns 500 error?**
```bash
gcloud run logs read houserite-api --region=us-central1 --limit 100
```

**Database connection fails?**
Check your `DATABASE_URL` in `.env.cloud` and ensure:
- Host is accessible from Cloud Run
- Credentials are correct
- Database exists

**Service won't deploy?**
```bash
# Check build logs
gcloud builds log LATEST

# Increase timeout
gcloud run deploy houserite-api \
  --timeout 3600
```

## 📚 Next Steps

1. Set up custom domain
2. Enable Cloud Monitoring
3. Set up Cloud Scheduler for maintenance tasks
4. Enable Cloud Backup for database
5. Create staging environment

**Full guide:** See [CLOUD_RUN_DEPLOYMENT.md](CLOUD_RUN_DEPLOYMENT.md)
