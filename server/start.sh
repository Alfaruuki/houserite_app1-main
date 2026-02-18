#!/bin/bash
# Startup script for Railway

echo "🚀 Starting Houserite API..."

# Initialize test data
python3 /app/init_test_data.py

# Start the application
exec uvicorn app.main:app \
    --host 0.0.0.0 \
    --port ${PORT:-8000} \
    --workers 1 \
    --log-level info
