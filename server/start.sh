#!/bin/bash
# Startup script for Cloud Run with better error handling

set -e  # Exit on any error

echo "🚀 Starting Houserite API..."

# Wait for database to be ready (with retries)
echo "⏳ Waiting for database connection..."
max_attempts=30
attempt=1

while [ $attempt -le $max_attempts ]; do
    if python3 -c "
import os
from sqlalchemy import create_engine
from sqlalchemy import text

db_url = os.getenv('DATABASE_URL')
try:
    engine = create_engine(db_url, echo=False, pool_pre_ping=True)
    with engine.connect() as conn:
        conn.execute(text('SELECT 1'))
    print('✅ Database connection successful')
    exit(0)
except Exception as e:
    print(f'Attempt {$attempt}/{max_attempts} - Database not ready: {e}')
    exit(1)
" 2>/dev/null; then
        break
    fi
    
    if [ $attempt -eq $max_attempts ]; then
        echo "❌ Failed to connect to database after $max_attempts attempts"
        exit 1
    fi
    
    attempt=$((attempt + 1))
    sleep 2
done

echo "✅ Database ready"

# Start the application with more detailed logging
echo "🎯 Starting uvicorn server..."
exec uvicorn app.main:app \
    --host 0.0.0.0 \
    --port ${PORT:-8000} \
    --workers 1 \
    --log-level info
