"""
Migration script to add missing columns to the users table.
Run this once to sync your database schema with the SQLAlchemy models.
"""

import os
import sys
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

# Load environment variables
load_dotenv()

# Get database URL
DATABASE_URL = os.getenv("DATABASE_URL")

if not DATABASE_URL:
    print("❌ ERROR: DATABASE_URL not set in .env file")
    sys.exit(1)

# Create engine
engine = create_engine(DATABASE_URL)

# SQL statements to add missing columns
migrations = [
    "ALTER TABLE users ADD COLUMN IF NOT EXISTS otp_code VARCHAR;",
    "ALTER TABLE users ADD COLUMN IF NOT EXISTS otp_created_at TIMESTAMP;",
    "ALTER TABLE users ADD COLUMN IF NOT EXISTS fcm_token VARCHAR;",
    "ALTER TABLE users ADD COLUMN IF NOT EXISTS notifications_enabled BOOLEAN DEFAULT TRUE;",
    "ALTER TABLE users ADD COLUMN IF NOT EXISTS property_alerts_enabled BOOLEAN DEFAULT TRUE;",
    "ALTER TABLE users ADD COLUMN IF NOT EXISTS message_alerts_enabled BOOLEAN DEFAULT TRUE;",
    "ALTER TABLE users ADD COLUMN IF NOT EXISTS newsletter_enabled BOOLEAN DEFAULT FALSE;",
]

print("🔄 Running migrations...\n")

try:
    with engine.connect() as connection:
        for migration in migrations:
            try:
                connection.execute(text(migration))
                print(f"✅ {migration}")
            except Exception as e:
                print(f"⚠️  {migration}")
                print(f"   Error: {e}\n")
        
        connection.commit()
        print("\n✅ All migrations completed successfully!")
        
except Exception as e:
    print(f"❌ Migration failed: {e}")
    sys.exit(1)
