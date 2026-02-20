# Google Cloud Storage Setup for Houserite

## Current Status
- ✅ Code is ready and deployed
- ❌ Cloud Storage (GCS) not configured
- Project ID: `housetop-487711` (europe-west1)

## Issue
The Cloud Run service is trying to access GCS but credentials are not properly configured.

## Solution: Setup GCS in Your GCP Project

### Method 1: Using Google Cloud Console (Easiest)

1. **Create the GCS Bucket**
   - Go to: https://console.cloud.google.com/storage
   - Click "Create Bucket"
   - Name: `houserite-property-images`
   - Location: `europe-west1`
   - Storage class: `Standard`
   - Click "Create"

2. **Grant Cloud Run Service Account Permission**
   - Go to: https://console.cloud.google.com/iam-admin/iam
   - Find: `houseapp@appspot.gserviceaccount.com` (Cloud Run default service account)
   - Click "Edit"
   - Add role: `Storage Object Admin`
   - Click "Save"

3. **Re-deploy Cloud Run**
   - After granting permissions, trigger a new deployment:
   ```bash
   cd /Users/alfaruuki/Desktop/houserite-backend
   git add Dockerfile
   git commit -m "Config: Use Cloud Run default service account for GCS"
   git push origin main
   ```
   - Go to: https://console.cloud.google.com/run/detail/europe-west1/houseapp
   - Wait for auto-deployment (triggered by git push)

### Method 2: Using gcloud CLI (If You Have It)

```bash
# Set project
export PROJECT_ID=housetop-487711
export REGION=europe-west1

# Create bucket
gsutil mb -p ${PROJECT_ID} -l ${REGION} gs://houserite-property-images

# Grant permission to Cloud Run service account
gsutil iam ch serviceAccount:houseapp@appspot.gserviceaccount.com:roles/storage.objectAdmin \
  gs://houserite-property-images
```

## Verification

After setup, test by:

1. **Upload a new property listing** in the app with images
2. **Check the logs** - should see:
   ```
   ✅ Cloud Storage available - Bucket: houserite-property-images
   ✅ Image uploaded to GCS: [filename].jpg
   📸 Image URL: https://storage.googleapis.com/houserite-property-images/...
   ```
3. **Images should display** without 404 errors

## Troubleshooting

If images still fail:
- Check Cloud Run logs: https://console.cloud.google.com/run/detail/europe-west1/houseapp/logs
- Verify bucket exists: https://console.cloud.google.com/storage/browser
- Verify service account has `Storage Object Admin` role
- Wait 2-3 minutes for Cloud Run to re-deploy after permission changes

## What's Configured Now

✅ Backend code enforces GCS (no local storage fallback)
✅ Images.py has detailed error logging
✅ Dockerfile ready for Cloud Run default service account
✅ `GCS_BUCKET_NAME` environment variable set

❌ Pending: Actual GCS bucket creation
❌ Pending: Service account permissions

## Next Steps

1. Create GCS bucket using Method 1 or 2 above
2. Wait 5 minutes for Cloud Run to re-deploy
3. Test by uploading a property with images
4. Images should now persist and load correctly!
