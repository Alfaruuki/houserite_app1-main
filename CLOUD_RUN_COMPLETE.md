# Complete Cloud Run Deployment Guide

This guide will help you deploy your Houserite API to Google Cloud Run in 20 minutes.

## 📋 Files Created for Deployment

```
server/
  ├── Dockerfile              # Container configuration
  ├── .dockerignore          # Files to exclude from Docker build
  ├── .env.cloud.example     # Example environment variables
  └── cloudbuild.yaml        # CI/CD configuration (optional)

Project Root:
  ├── deploy.sh              # Automated deployment script
  ├── CLOUD_RUN_QUICKSTART.md    # Quick start guide (START HERE)
  └── CLOUD_RUN_DEPLOYMENT.md    # Detailed documentation
```

## 🚀 Quick Start (20 minutes)

### 1. Install Google Cloud SDK

**macOS:**
```bash
brew install --cask google-cloud-sdk
gcloud init
gcloud auth login
```

**Linux/Windows:** https://cloud.google.com/sdk/docs/install

### 2. Set Up GCP Project

```bash
# Set your project ID
export PROJECT_ID="your-gcp-project-id"
gcloud config set project $PROJECT_ID

# Enable required services
gcloud services enable run.googleapis.com
gcloud services enable cloudbuild.googleapis.com
gcloud services enable containerregistry.googleapis.com
gcloud services enable sqladmin.googleapis.com
```

### 3. Create PostgreSQL Database

**Option A: Cloud SQL (Recommended)**
```bash
# Create PostgreSQL instance (this takes ~3-5 minutes)
gcloud sql instances create houserite-db \
  --database-version=POSTGRES_15 \
  --tier=db-f1-micro \
  --region=us-central1 \
  --assign-ip

# Create database
gcloud sql databases create houseriteapp --instance=houserite-db

# Create user (set a strong password)
gcloud sql users create postgres --instance=houserite-db --password
```

Get your connection details:
```bash
# External IP (for external apps)
gcloud sql instances describe houserite-db --format='value(ipAddresses[0].ipAddress)'

# Connection name (for Cloud Run with Cloud SQL Connector)
gcloud sql instances describe houserite-db --format='value(connectionName)'
```

**Option B: Use Existing Database**
If you have an existing PostgreSQL, just note the connection string.

### 4. Configure Environment Variables

```bash
# Copy example file
cp server/.env.cloud.example server/.env.cloud

# Edit it with your values
nano server/.env.cloud
```

**Example `.env.cloud`:**
```
# For Cloud SQL (use this if you created Cloud SQL instance above)
DATABASE_URL=postgresql://postgres:your_password@YOUR_CLOUDSQL_IP:5432/houseriteapp

# For external database
# DATABASE_URL=postgresql://postgres:your_password@your.database.host:5432/houseriteapp

SECRET_KEY=generate-a-random-string-here
FIREBASE_PROJECT_ID=your-firebase-project-id
ENVIRONMENT=production
```

### 5. Deploy to Cloud Run

**Using the automated script (easiest):**
```bash
./deploy.sh
```

**Or manually:**
```bash
cd server
docker build -t gcr.io/$PROJECT_ID/houserite-api:latest .
docker push gcr.io/$PROJECT_ID/houserite-api:latest
cd ..

gcloud run deploy houserite-api \
  --image gcr.io/$PROJECT_ID/houserite-api:latest \
  --region us-central1 \
  --allow-unauthenticated \
  --memory 512Mi \
  --max-instances 100
```

### 6. Get Your Service URL

```bash
gcloud run services describe houserite-api \
  --region=us-central1 \
  --format='value(status.url)'
```

You'll get something like: `https://houserite-api-xxxxx.run.app`

### 7. Test Your API

```bash
# Replace with your actual URL
curl https://houserite-api-xxxxx.run.app/docs
```

You should see the Swagger UI.

### 8. Update Flutter App

In your Flutter project, update the API base URL:

**Find where you define API_BASE_URL:**
```bash
grep -r "API_BASE_URL\|api_url\|baseUrl" client/lib/
```

Update it to your Cloud Run URL:
```dart
const String API_BASE_URL = 'https://houserite-api-xxxxx.run.app';
```

## 🔧 Common Configuration Tasks

### Connect Cloud SQL to Cloud Run

If using Cloud SQL, update your deployment:

```bash
gcloud run deploy houserite-api \
  --image gcr.io/$PROJECT_ID/houserite-api:latest \
  --region us-central1 \
  --add-cloudsql-instances PROJECT_ID:us-central1:houserite-db \
  --set-env-vars "DATABASE_URL=postgresql://postgres:YOUR_PASSWORD@/houseriteapp?host=/cloudsql/PROJECT_ID:us-central1:houserite-db"
```

### Use Secret Manager for Sensitive Data

```bash
# Create a secret
echo -n "postgresql://postgres:password@host/db" | \
  gcloud secrets create DATABASE_URL --data-file=-

# Update deployment to use secret
gcloud run deploy houserite-api \
  --update-secrets=DATABASE_URL=DATABASE_URL:latest
```

### Set Up Custom Domain

```bash
gcloud run domain-mappings create \
  --service=houserite-api \
  --domain=api.yourdomain.com \
  --region=us-central1

# Follow the DNS setup instructions provided
```

### Enable HTTPS-only

```bash
gcloud run services update houserite-api \
  --region=us-central1 \
  --ingress=internal-and-cloud-load-balancing
```

## 📊 Monitoring & Logs

### View Logs

```bash
# Last 50 lines
gcloud run logs read houserite-api --region=us-central1 --limit 50

# Stream logs in real-time
gcloud run logs read houserite-api --region=us-central1 --follow

# View specific error
gcloud run logs read houserite-api --region=us-central1 | grep ERROR
```

### Check Service Status

```bash
gcloud run services describe houserite-api --region=us-central1

# Open metrics dashboard
gcloud run services describe houserite-api \
  --region=us-central1 \
  --format='value(status.url)' \
  | xargs -I {} echo "Dashboard: https://console.cloud.google.com/run/detail/us-central1/houserite-api"
```

### View Metrics in Console

Open: https://console.cloud.google.com/run/detail/us-central1/houserite-api

## 🔒 Security Checklist

- [ ] Change `ALLOWED_ORIGINS` from `*` to your actual domain
- [ ] Use strong `SECRET_KEY` (minimum 32 characters)
- [ ] Store `DATABASE_URL` in Secret Manager
- [ ] Enable database backups
- [ ] Set `--no-allow-unauthenticated` if your API requires auth
- [ ] Enable Cloud Armor for DDoS protection
- [ ] Use custom domain with SSL certificate
- [ ] Review Cloud Run security settings

## 💰 Cost Estimate

| Service | Free Tier | Cost After |
|---------|-----------|-----------|
| Cloud Run | 2M requests/month | $0.40 per M requests + compute |
| Cloud SQL (db-f1-micro) | 30 days | ~$10/month |
| Compute time | Included in free tier | ~$0.0000247/vCPU-second |

**Estimated monthly cost for small app:** $10-20

## ❓ Troubleshooting

### Deployment fails: "Permission denied"
```bash
gcloud auth login
gcloud auth application-default login
```

### API returns 500 errors
```bash
gcloud run logs read houserite-api --region=us-central1 --limit 100
```

### Database connection timeout
- Check if database is accessible from Cloud Run's IP
- Verify `DATABASE_URL` format
- Test database connectivity:
```bash
gcloud sql connect houserite-db --user=postgres
```

### Service timeout (504 errors)
```bash
# Increase timeout
gcloud run services update houserite-api \
  --region=us-central1 \
  --timeout 3600
```

### Out of memory
```bash
# Increase memory
gcloud run services update houserite-api \
  --region=us-central1 \
  --memory 1Gi
```

## 🎯 Next Steps

1. **Set up CI/CD**: Configure GitHub Actions or Cloud Build for auto-deployment
2. **Monitor**: Set up Cloud Monitoring alerts
3. **Database backups**: Enable automated backups
4. **Staging**: Create a staging environment
5. **Analytics**: Add monitoring and logging

## 📚 Useful Commands Reference

```bash
# Deploy
./deploy.sh

# View service
gcloud run services describe houserite-api --region=us-central1

# Update service
gcloud run services update houserite-api --region=us-central1 --memory 1Gi

# View logs
gcloud run logs read houserite-api --region=us-central1 --follow

# Delete service (WARNING: irreversible)
gcloud run services delete houserite-api --region=us-central1

# List all services
gcloud run services list --region=us-central1

# Check service metrics
gcloud monitoring metrics-descriptors list --filter='Cloud Run'
```

## 📖 Full Documentation

- [CLOUD_RUN_QUICKSTART.md](CLOUD_RUN_QUICKSTART.md) - Quick reference
- [CLOUD_RUN_DEPLOYMENT.md](CLOUD_RUN_DEPLOYMENT.md) - Detailed guide
- Official: https://cloud.google.com/run/docs

---

**Questions?** Check the logs first:
```bash
gcloud run logs read houserite-api --region=us-central1 --limit 100
```
