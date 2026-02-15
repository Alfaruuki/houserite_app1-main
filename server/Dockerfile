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

# Make startup script executable
RUN chmod +x /app/start.sh

# Create necessary directories for uploads and ensure they're writable
RUN mkdir -p /app/uploads/property_images && chmod -R 777 /app/uploads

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
ENV PYTHONUNBUFFERED=1

# Run the application - listen on 0.0.0.0 for Cloud Run
CMD ["/app/start.sh"]
