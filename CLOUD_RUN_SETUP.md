# ✅ Cloud Run Deployment Complete

Your FastAPI backend is now ready to deploy to Google Cloud Run!

## 📦 What Was Created

### Deployment Files
- **[Dockerfile](server/Dockerfile)** - Docker container configuration for Cloud Run
- **[.dockerignore](server/.dockerignore)** - Files to exclude from Docker build
- **[cloudbuild.yaml](server/cloudbuild.yaml)** - CI/CD configuration (optional)
- **[config.py](server/app/config.py)** - Environment configuration management

### Documentation & Scripts
- **[deploy.sh](deploy.sh)** - Automated deployment script (executable)
- **[CLOUD_RUN_QUICKSTART.md](CLOUD_RUN_QUICKSTART.md)** - 20-minute quick start guide ⭐ **START HERE**
- **[CLOUD_RUN_DEPLOYMENT.md](CLOUD_RUN_DEPLOYMENT.md)** - Detailed deployment guide
- **[CLOUD_RUN_COMPLETE.md](CLOUD_RUN_COMPLETE.md)** - Complete reference with troubleshooting
- **[server/.env.cloud.example](server/.env.cloud.example)** - Environment variables template

## 🚀 Quick Start (20 minutes)

### 1. Install Google Cloud SDK
```bash
brew install --cask google-cloud-sdk
gcloud auth login
```

### 2. Set Up GCP Project
```bash
export PROJECT_ID="your-gcp-project-id"
gcloud config set project $PROJECT_ID

# Enable required APIs
gcloud services enable run.googleapis.com
gcloud services enable sqladmin.googleapis.com
gcloud services enable cloudbuild.googleapis.com
```

### 3. Create PostgreSQL Database
```bash
# Create Cloud SQL instance
gcloud sql instances create houserite-db \
  --database-version=POSTGRES_15 \
  --tier=db-f1-micro \
  --region=us-central1 \
  --assign-ip

# Create database
gcloud sql databases create houseriteapp --instance=houserite-db

# Create user
gcloud sql users create postgres --instance=houserite-db --password
```

### 4. Configure Environment
```bash
cp server/.env.cloud.example server/.env.cloud

# Edit with your values (database URL, secret key, etc.)
nano server/.env.cloud
```

### 5. Deploy
```bash
# Easiest way - use the automated script
./deploy.sh

# Or manually:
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

### 6. Get Your API URL
```bash
gcloud run services describe houserite-api \
  --region=us-central1 \
  --format='value(status.url)'
```

### 7. Update Flutter App
In your Flutter project, find where API_BASE_URL is defined and update it:
```dart
const String API_BASE_URL = 'https://houserite-api-xxxxx.run.app';
```

### 8. Test
```bash
# Visit the API docs
curl https://YOUR_SERVICE_URL/docs

# Check logs
gcloud run logs read houserite-api --region=us-central1 --follow
```

## 📊 Costs
- **Cloud Run**: Free for first 2M requests/month, then ~$0.40 per million requests
- **Cloud SQL**: ~$10/month for db-f1-micro instance
- **Total monthly**: $10-20 for a small app

## 🔒 Security Tips
1. Change `ALLOWED_ORIGINS` from `*` to your actual domain
2. Use strong `SECRET_KEY` (minimum 32 characters)
3. Store `DATABASE_URL` in Google Secret Manager
4. Enable database backups
5. Use a custom domain with SSL certificate

## 📖 Documentation Files

| File | Purpose |
|------|---------|
| **CLOUD_RUN_QUICKSTART.md** | 20-minute quick start (recommended) |
| **CLOUD_RUN_DEPLOYMENT.md** | Full detailed deployment guide |
| **CLOUD_RUN_COMPLETE.md** | Complete reference with examples |
| **deploy.sh** | Automated deployment script |

## ✅ Deployment Checklist

- [ ] Google Cloud SDK installed
- [ ] GCP project created with billing enabled
- [ ] Cloud SQL instance created
- [ ] `server/.env.cloud` configured with production values
- [ ] Docker installed locally
- [ ] Deployment completed successfully
- [ ] API URL obtained
- [ ] Flutter app updated with new API URL
- [ ] API tested (visit `/docs` endpoint)
- [ ] Logs checked for errors

## 🆘 Common Issues

**Docker not found?**
```bash
docker --version  # Check installation
# Install from: https://www.docker.com/products/docker-desktop
```

**gcloud permission denied?**
```bash
gcloud auth login
gcloud auth application-default login
```

**Database connection fails?**
```bash
gcloud sql connect houserite-db --user=postgres
```

**Service won't deploy?**
```bash
gcloud builds log LATEST  # Check build errors
gcloud run logs read houserite-api --region=us-central1 --limit 100
```

## 📚 Next Steps

1. **CI/CD Pipeline** - Set up automatic deployments with GitHub Actions
2. **Custom Domain** - Configure a custom domain name
3. **Monitoring** - Set up Cloud Monitoring alerts
4. **Database Backups** - Enable automated backups
5. **Staging Environment** - Create a staging instance for testing

## 🎯 You're Ready!

Your API infrastructure is complete. All deployment files are ready and documented.

**Next action:** Read [CLOUD_RUN_QUICKSTART.md](CLOUD_RUN_QUICKSTART.md) and run `./deploy.sh`

---

**Questions?** Check the detailed guides or view logs:
```bash
gcloud run logs read houserite-api --region=us-central1 --limit 100
```
