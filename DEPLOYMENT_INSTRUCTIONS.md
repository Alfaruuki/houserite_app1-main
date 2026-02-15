# Deployment Instructions - Image Fix

## Current Status
✅ All code changes committed to GitHub  
✅ Database updated with placeholder images  
✅ Ready to deploy to Cloud Run  

## One-Command Deployment

Run this command to deploy the updated backend with image fix:

```bash
gcloud run deploy houserite-app1-main \
  --source . \
  --region europe-west4 \
  --allow-unauthenticated \
  --memory 1Gi \
  --cpu 1
```

This will:
1. Build the Docker image with the new image handling code
2. Deploy to Cloud Run with Google Cloud Storage support
3. Keep all environment variables and secrets intact
4. Update the service while maintaining zero downtime

## Manual Deployment Steps

If the one-command deployment doesn't work:

### Step 1: Build Docker Image
```bash
cd server
docker build -t gcr.io/YOUR_PROJECT_ID/houserite-api:latest .
docker push gcr.io/YOUR_PROJECT_ID/houserite-api:latest
```

### Step 2: Deploy to Cloud Run
```bash
gcloud run deploy houserite-app1-main \
  --image gcr.io/YOUR_PROJECT_ID/houserite-api:latest \
  --region europe-west4 \
  --allow-unauthenticated \
  --set-env-vars "GCS_BUCKET_NAME=houserite-property-images"
```

### Step 3: Verify Deployment
```bash
# Check service is running
gcloud run services list --region=europe-west4

# View logs
gcloud run logs read houserite-app1-main --region=europe-west4 --limit=50
```

## What Gets Deployed

- ✅ Enhanced image upload endpoint (with GCS support)
- ✅ Improved image serving (with fallback logic)
- ✅ Google Cloud Storage integration
- ✅ All previous functionality unchanged
- ✅ Database connection (unchanged)
- ✅ Email service (unchanged)
- ✅ Authentication (unchanged)

## Post-Deployment

### Verify images work:
1. Open the Houserite app
2. Browse properties - all images should load
3. Click on a property - detail view should display images
4. Upload a new property image - should save correctly

### Check Cloud Run logs:
```bash
gcloud run logs read houserite-app1-main --region=europe-west4 --limit=100
```

Look for:
```
✅ Cloud Storage is available
📸 Image URL: https://...
```

## Optional: Set Up Google Cloud Storage (Recommended)

For persistent image storage:

```bash
# 1. Create GCS bucket
gsutil mb -c STANDARD -l europe-west4 gs://houserite-property-images

# 2. Grant service account permission
gcloud projects add-iam-policy-binding YOUR_PROJECT_ID \
  --member=serviceAccount:houserite-backend@YOUR_PROJECT_ID.iam.gserviceaccount.com \
  --role=roles/storage.objectAdmin

# 3. Redeploy Cloud Run (will auto-detect GCS)
gcloud run deploy houserite-app1-main \
  --source . \
  --region europe-west4 \
  --allow-unauthenticated
```

## Rollback (if needed)

If something goes wrong:

```bash
# Rollback to previous revision
gcloud run deploy houserite-app1-main \
  --image gcr.io/YOUR_PROJECT_ID/houserite-api:previous-tag \
  --region europe-west4 \
  --allow-unauthenticated
```

Or use Cloud Run console:
1. Go to Cloud Run console
2. Click on houserite-app1-main service
3. Click "Revisions" tab
4. Click the previous working revision
5. Click "Set as Latest"

## Troubleshooting

**Images still show errors after deployment:**
1. Hard refresh the app (swipe down to refresh)
2. Clear app cache: Settings → Apps → Houserite → Clear Cache
3. Check Cloud Run logs for errors

**GCS not initialized warning:**
- This is normal if GCS is not set up yet
- The app falls back to local storage automatically
- Images still work fine with placeholder URLs

**503/504 errors on image endpoints:**
1. Wait 5 minutes for deployment to finish
2. Check service quotas in Cloud Run
3. Increase memory/CPU if needed

---

**Backend Version**: v2.1.0 (with Cloud Storage support)  
**Deployment Date**: February 15, 2026  
**Status**: Ready to deploy
