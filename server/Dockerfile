# Use Python 3.11 slim image
FROM python:3.11-slim

# Set working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    postgresql-client \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY . .

# Expose port 8000
EXPOSE 8000

# Set environment variables for Cloud Run
# DATABASE_URL will be overridden by Cloud Run secrets if configured, this is fallback
ENV DATABASE_URL=postgresql://neondb_owner:npg_z3HqMp8eynod@ep-green-hat-abulvi7c-pooler.eu-west-2.aws.neon.tech/houseriteapp?sslmode=require&channel_binding=require
ENV SECRET_KEY=your-secret-key-here-change-in-production
ENV SMTP_SERVER=smtp.gmail.com
ENV SMTP_PORT=587
ENV SMTP_USERNAME=umarpharuki1@gmail.com
ENV SMTP_PASSWORD="zpfs skut zfmk mdzs"
ENV GCS_BUCKET_NAME=houserite-property-images
ENV GOOGLE_APPLICATION_CREDENTIALS=/app/firebase-adminsdk.json

# Run the application - listen on 0.0.0.0 for Cloud Run
CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port ${PORT:-8000}"]
