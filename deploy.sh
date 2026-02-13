#!/bin/bash

# Houserite API - Cloud Run Deployment Script
# Usage: ./deploy.sh

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== Houserite API Cloud Run Deployment ===${NC}\n"

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    echo -e "${RED}Error: gcloud CLI is not installed${NC}"
    echo "Install from: https://cloud.google.com/sdk/docs/install"
    exit 1
fi

# Get current project
PROJECT_ID=$(gcloud config get-value project)
if [ -z "$PROJECT_ID" ]; then
    echo -e "${RED}Error: No GCP project set${NC}"
    echo "Set with: gcloud config set project YOUR_PROJECT_ID"
    exit 1
fi

echo -e "${GREEN}Project ID: $PROJECT_ID${NC}\n"

# Check if .env.cloud exists
if [ ! -f "server/.env.cloud" ]; then
    echo -e "${YELLOW}Warning: server/.env.cloud not found${NC}"
    echo "Create this file with your production environment variables"
    exit 1
fi

# Load environment variables
export $(cat server/.env.cloud | xargs)

echo -e "${YELLOW}Step 1: Building Docker image...${NC}"
cd server
docker build -t gcr.io/$PROJECT_ID/houserite-api:latest .
cd ..

echo -e "${GREEN}✓ Docker build complete${NC}\n"

echo -e "${YELLOW}Step 2: Pushing image to Container Registry...${NC}"
docker push gcr.io/$PROJECT_ID/houserite-api:latest

echo -e "${GREEN}✓ Image pushed${NC}\n"

echo -e "${YELLOW}Step 3: Deploying to Cloud Run...${NC}"

# Check if service exists
if gcloud run services describe houserite-api --region=us-central1 &> /dev/null; then
    echo "Service exists, updating..."
    gcloud run deploy houserite-api \
      --image gcr.io/$PROJECT_ID/houserite-api:latest \
      --region us-central1 \
      --platform managed \
      --no-traffic
else
    echo "Creating new service..."
    gcloud run deploy houserite-api \
      --image gcr.io/$PROJECT_ID/houserite-api:latest \
      --region us-central1 \
      --platform managed \
      --allow-unauthenticated \
      --memory 512Mi \
      --cpu 1 \
      --max-instances 100
fi

echo -e "${GREEN}✓ Deployment complete${NC}\n"

# Get service URL
SERVICE_URL=$(gcloud run services describe houserite-api --region=us-central1 --format='value(status.url)')

echo -e "${GREEN}=== Deployment Successful ===${NC}"
echo -e "Service URL: ${GREEN}$SERVICE_URL${NC}"
echo -e "\nNext steps:"
echo "1. Update Flutter app with: $SERVICE_URL"
echo "2. Test API: $SERVICE_URL/docs"
echo "3. View logs: gcloud run logs read houserite-api --region=us-central1"
