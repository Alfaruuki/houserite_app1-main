"""
Migration script to add profile_picture_url column to users table
"""
import os
from sqlalchemy import text
from app.database import engine

def add_profile_picture_column():
    with engine.connect() as connection:
        try:
            # Add the profile_picture_url column if it doesn't exist
            connection.execute(text("""
                ALTER TABLE users 
                ADD COLUMN profile_picture_url VARCHAR;
            """))
            connection.commit()
            print("✅ Successfully added profile_picture_url column to users table")
        except Exception as e:
            if "already exists" in str(e):
                print("ℹ️ Column profile_picture_url already exists")
            else:
                print(f"❌ Error: {e}")
                raise

if __name__ == "__main__":
    add_profile_picture_column()
