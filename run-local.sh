#!/bin/bash

# Houserite API - Local Development Script
# Run your Flask/FastAPI backend locally on localhost:8000

set -e

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== Houserite API - Local Development ===${NC}\n"

# Check if .env file exists
if [ ! -f "server/.env" ]; then
    echo -e "${RED}Error: server/.env not found${NC}"
    echo "Please create this file with your local database credentials"
    exit 1
fi

# Load environment variables
export $(cat server/.env | xargs)

# Check if Python is installed
if ! command -v python3 &> /dev/null; then
    echo -e "${RED}Error: Python 3 is not installed${NC}"
    echo "Install Python 3.11 or higher"
    exit 1
fi

# Install dependencies
echo -e "${YELLOW}Installing Python dependencies...${NC}"
cd server
pip install -r requirements.txt
cd ..

echo -e "${GREEN}✓ Dependencies installed${NC}\n"

# Run the FastAPI application
echo -e "${YELLOW}Starting FastAPI server on http://localhost:8000${NC}"
echo -e "${YELLOW}Health check: http://localhost:8000/health${NC}"
echo -e "${YELLOW}API Documentation: http://localhost:8000/docs${NC}\n"

cd server
uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
