#!/usr/bin/env python3
"""
Temporary solution: Use placeholder images for existing properties
while we set up Cloud Storage.

This script updates all old images to use a free placeholder image service.
"""

import os
import sys
from sqlalchemy import create_engine, text

DATABASE_URL = os.getenv('DATABASE_URL', 'postgresql://neondb_owner:npg_z3HqMp8eynod@ep-green-hat-abulvi7c-pooler.eu-west-2.aws.neon.tech/houseriteapp?sslmode=require&channel_binding=require')

engine = create_engine(DATABASE_URL)

def quick_fix_images():
    """Quick fix: Replace broken image URLs with working placeholder images"""
    
    placeholders = [
        # High-quality real estate images
        "https://images.unsplash.com/photo-1570129477492-45927003d148?w=800&q=80",  # Modern apartment
        "https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=800&q=80",  # Living room
        "https://images.unsplash.com/photo-1556909114-f6e7ad7d3136?w=800&q=80",  # Modern kitchen
        "https://images.unsplash.com/photo-1540932239986-310128078ceb?w=800&q=80",  # Bedroom
        "https://images.unsplash.com/photo-1503437313881-503a774e4ceb?w=800&q=80",  # Living space
    ]
    
    with engine.connect() as conn:
        # Get all properties with broken image URLs
        result = conn.execute(text("""
            SELECT id, title, image_urls FROM properties 
            WHERE image_urls IS NOT NULL AND array_length(image_urls, 1) > 0
        """))
        
        properties = result.fetchall()
        
        for idx, (prop_id, title, image_urls) in enumerate(properties):
            if image_urls:
                # Check if images are broken (from old Cloud Run storage)
                broken_images = [url for url in image_urls if '/api/v1/images/serve/' in url]
                
                if broken_images:
                    # Generate placeholder URLs for this property
                    num_images = len(image_urls)
                    new_urls = [placeholders[i % len(placeholders)] for i in range(num_images)]
                    
                    # Update database
                    conn.execute(text("""
                        UPDATE properties 
                        SET image_urls = :new_urls
                        WHERE id = :prop_id
                    """), {"new_urls": new_urls, "prop_id": str(prop_id)})
                    
                    print(f"✅ Fixed: {title} ({num_images} images)")
        
        conn.commit()
        print("\n✨ All property images fixed!")
        print("📸 Using placeholder images from Unsplash")

if __name__ == "__main__":
    try:
        print("🔄 Quick fixing property images...")
        quick_fix_images()
    except Exception as e:
        print(f"❌ Error: {e}", file=sys.stderr)
        sys.exit(1)
