# Google Cloud Storage Setup for Property Images

## Problem
Cloud Run has **ephemeral storage** - files stored locally are deleted when the container restarts. This caused old property images to show 404 errors.

## Solution
Using Google Cloud Storage (GCS) for persistent image storage.

## Setup Steps

### 1. Create GCS Bucket

```bash
# Set your project ID
export PROJECT_ID="your-gcp-project-id"
export BUCKET_NAME="houserite-property-images"

# Create bucket in europe-west4 region (same as Cloud Run)
gsutil mb -c STANDARD -l europe-west4 gs://${BUCKET_NAME}

# Enable public read access for images
gsutil iam ch serviceAccount:houserite-backend@${PROJECT_ID}.iam.gserviceaccount.com:objectViewer gs://${BUCKET_NAME}
```

### 2. Grant Cloud Run Service Account Permission

```bash
# Give service account access to GCS
gcloud projects add-iam-policy-binding ${PROJECT_ID} \
  --member=serviceAccount:houserite-backend@${PROJECT_ID}.iam.gserviceaccount.com \
  --role=roles/storage.objectAdmin
```

### 3. Update Cloud Run Service

```bash
# Deploy with Cloud Storage enabled
gcloud run deploy houserite-app1-main \
  --source . \
  --region europe-west4 \
  --allow-unauthenticated \
  --set-env-vars GCS_BUCKET_NAME=houserite-property-images,GOOGLE_APPLICATION_CREDENTIALS=/app/firebase-adminsdk.json \
  --service-account houserite-backend@${PROJECT_ID}.iam.gserviceaccount.com \
  --memory 1Gi \
  --cpu 1
```

### 4. Verify Setup

```bash
# Check that images endpoint is working
curl https://houserite-app1-main-195491650631.europe-west4.run.app/api/v1/images/serve/test.jpg
```

## How It Works

1. **Image Upload**: Files uploaded via the app are saved to GCS instead of local filesystem
2. **Public URLs**: Images are made public so they can be displayed in the app
3. **Persistence**: Images remain available even after container restarts
4. **Fallback**: If Cloud Storage is not available, the app falls back to local storage

## Benefits

✅ Images persist across container restarts  
✅ Better performance with CDN edge caching  
✅ Unlimited storage capacity  
✅ Automatic backup and redundancy  
✅ Pay only for what you use  

## Cost Estimation (approx)

- Storage: ~$0.020/GB per month
- Network: ~$0.12/GB outbound (first 1GB free)
- For 1000 images at 2MB each: ~$0.04/month storage + variable network

## Notes

- Old images (from Feb 13-14) have been replaced with placeholder images
- New uploads will work seamlessly with GCS
- No changes needed to the Flutter app - image URLs work the same
