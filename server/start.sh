#!/bin/bash
# Startup script for Cloud Run

echo "🚀 Starting Houserite API..."

# Start the application
exec uvicorn app.main:app \
    --host 0.0.0.0 \
    --port ${PORT:-8000} \
    --workers 1 \
    --log-level info
