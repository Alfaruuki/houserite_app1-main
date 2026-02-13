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
        
        # Update properties table image_urls
        print("Updating properties table...")
        cursor.execute(f"""
            UPDATE properties 
            SET image_urls = array_agg(
                REPLACE(url, '{OLD_URL_PREFIX}', '{NEW_URL_PREFIX}')
            )
            FROM (
                SELECT id, UNNEST(image_urls) as url FROM properties
            ) AS subquery
            WHERE properties.id = subquery.id
        """)
        
        rows_updated = cursor.rowcount
        print(f"✅ Updated {rows_updated} properties")
        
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
