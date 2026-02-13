# Cloud Run Deployment Guide for Houserite API

## Prerequisites
1. Google Cloud Platform account with billing enabled
2. `gcloud` CLI installed locally
3. Docker installed (optional, but recommended for testing)
4. PostgreSQL database (Cloud SQL or external)

## Step 1: Set Up Google Cloud Project

```bash
# Set your project ID
export PROJECT_ID="your-gcp-project-id"
gcloud config set project $PROJECT_ID

# Enable required APIs
gcloud services enable run.googleapis.com
gcloud services enable cloudbuild.googleapis.com
gcloud services enable containerregistry.googleapis.com
gcloud services enable sqladmin.googleapis.com
```

## Step 2: Set Up PostgreSQL Database

### Option A: Using Cloud SQL (Recommended)
```bash
# Create Cloud SQL instance
gcloud sql instances create houserite-db \
  --database-version=POSTGRES_15 \
  --tier=db-f1-micro \
  --region=us-central1

# Create database
gcloud sql databases create houseriteapp \
  --instance=houserite-db

# Create user
gcloud sql users create postgres \
  --instance=houserite-db \
  --password

# Get the Cloud SQL connection name (you'll need this)
gcloud sql instances describe houserite-db --format='value(connectionName)'
```

### Option B: Using External PostgreSQL
If you're using an external database, ensure it's accessible from Cloud Run (firewall rules configured).

## Step 3: Update Environment Variables

Create a `.env.cloud` file with production values:
```
DATABASE_URL=postgresql://postgres:your_password@your_host:5432/houseriteapp
SECRET_KEY=your-secure-secret-key-here
FIREBASE_PROJECT_ID=your-firebase-project-id
```

## Step 4: Build and Push Docker Image

```bash
# Navigate to server directory
cd server

# Build the Docker image
docker build -t gcr.io/$PROJECT_ID/houserite-api:latest .

# Push to Google Container Registry
docker push gcr.io/$PROJECT_ID/houserite-api:latest
```

## Step 5: Deploy to Cloud Run

### Option A: Using gcloud CLI (Recommended)
```bash
# Create a .env.yaml file with environment variables
# (Cloud Run uses secrets and environment variables)

gcloud run deploy houserite-api \
  --image gcr.io/$PROJECT_ID/houserite-api:latest \
  --platform managed \
  --region us-central1 \
  --allow-unauthenticated \
  --set-env-vars="DATABASE_URL=postgresql://postgres:password@cloudsql-connection/houseriteapp" \
  --memory 512Mi \
  --cpu 1 \
  --timeout 3600s \
  --max-instances 100
```

### Option B: Using Cloud Build (CI/CD)
```bash
# Push to GitHub (already done)
# Create a Cloud Build trigger in GCP Console:
# 1. Go to Cloud Build > Triggers
# 2. Create New Trigger
# 3. Connect GitHub repo
# 4. Point to cloudbuild.yaml
# 5. Set environment variables in trigger settings

# Or deploy manually with:
gcloud builds submit \
  --config=server/cloudbuild.yaml \
  --substitutions=_REGION="us-central1"
```

## Step 6: Configure Cloud SQL Proxy (if using Cloud SQL)

Update your Dockerfile if using Cloud SQL:
```dockerfile
# Add Cloud SQL Proxy to the image
RUN wget https://dl.google.com/cloudsql/cloud_sql_proxy.linux.amd64 -O cloud_sql_proxy
RUN chmod +x cloud_sql_proxy
```

Or use Cloud Run's Cloud SQL Connector:
```bash
gcloud run deploy houserite-api \
  --image gcr.io/$PROJECT_ID/houserite-api:latest \
  --region us-central1 \
  --add-cloudsql-instances PROJECT_ID:us-central1:houserite-db \
  --set-env-vars="DATABASE_URL=postgresql://postgres:password@/houseriteapp?host=/cloudsql/PROJECT_ID:us-central1:houserite-db"
```

## Step 7: Verify Deployment

```bash
# Get the service URL
gcloud run services describe houserite-api --region=us-central1 --format='value(status.url)'

# Test the API
curl https://your-service-url.run.app/docs

# Check logs
gcloud run logs read houserite-api --region=us-central1 --limit 50
```

## Step 8: Update Flutter App

In your Flutter app, update the API base URL:

File: `client/lib/main.dart` or your API configuration file

```dart
// Change from localhost to Cloud Run URL
const String API_BASE_URL = 'https://houserite-api-xxxxx.run.app';
```

## Step 9: Set Up Custom Domain (Optional)

```bash
gcloud run domain-mappings create \
  --service=houserite-api \
  --domain=api.yourdomain.com \
  --region=us-central1
```

Follow the DNS setup instructions provided.

## Troubleshooting

### Check deployment status
```bash
gcloud run services describe houserite-api --region=us-central1
```

### View real-time logs
```bash
gcloud run logs read houserite-api --region=us-central1 --limit 100 --follow
```

### Database connection issues
```bash
# Test Cloud SQL connection
gcloud sql connect houserite-db --user=postgres
```

### Increase timeout or memory if needed
```bash
gcloud run services update houserite-api \
  --region=us-central1 \
  --memory 1Gi \
  --timeout 3600
```

## Pricing & Monitoring

- **Cloud Run**: ~$0.40 per million requests + compute time
- **Cloud SQL**: Starting at ~$10/month for f1-micro instance
- Monitor in GCP Console: Cloud Run > houserite-api > Metrics

## Next Steps

1. Set up CI/CD with Cloud Build triggers
2. Configure custom domain
3. Enable Cloud Armor for security
4. Set up monitoring and alerts
5. Enable backup for database
