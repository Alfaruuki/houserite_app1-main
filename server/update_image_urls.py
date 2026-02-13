#!/usr/bin/env python3
"""
Script to update image URLs in the database from localhost to Cloud Run URL
"""

import psycopg2
import os
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL", "postgresql://neondb_owner:npg_z3HqMp8eynod@ep-green-hat-abulvi7c-pooler.eu-west-2.aws.neon.tech/houseriteapp?sslmode=require&channel_binding=require")

# Replace localhost URLs with Cloud Run URL
OLD_URL_PREFIX = "http://localhost:8000"
NEW_URL_PREFIX = "https://houserite-app1-main-195491650631.europe-west4.run.app"

def update_urls():
    try:
        # Connect to database
        conn = psycopg2.connect(DATABASE_URL)
        cursor = conn.cursor()
        
        # Set search_path to public schema
        cursor.execute("SET search_path TO public")
        
        # Get all properties with image URLs
        print("Fetching properties with image URLs...")
        cursor.execute("SELECT id, image_urls FROM properties WHERE image_urls IS NOT NULL")
        properties = cursor.fetchall()
        
        updated_count = 0
        for prop_id, image_urls in properties:
            if image_urls and isinstance(image_urls, list):
                # Update URLs using Python string replacement
                updated_urls = [url.replace(OLD_URL_PREFIX, NEW_URL_PREFIX) if isinstance(url, str) else url for url in image_urls]
                
                # Check if any URLs changed
                if updated_urls != image_urls:
                    cursor.execute(
                        "UPDATE properties SET image_urls = %s WHERE id = %s",
                        (updated_urls, prop_id)
                    )
                    updated_count += 1
                    print(f"  ✓ Updated property {prop_id}")
        
        print(f"✅ Updated {updated_count} properties")
        
        # Commit changes
        conn.commit()
        cursor.close()
        conn.close()
        
        print("✅ Image URLs updated successfully!")
        
    except Exception as e:
        print(f"❌ Error updating URLs: {e}")
        raise

if __name__ == "__main__":
    update_urls()
