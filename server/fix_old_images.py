#!/usr/bin/env python3
"""
Fix old property images by replacing broken URLs with placeholder image.
This is needed because Cloud Run has ephemeral storage.
"""

import os
from sqlalchemy import create_engine, text

DATABASE_URL = os.getenv('DATABASE_URL', 'postgresql://neondb_owner:npg_z3HqMp8eynod@ep-green-hat-abulvi7c-pooler.eu-west-2.aws.neon.tech/houseriteapp?sslmode=require&channel_binding=require')

engine = create_engine(DATABASE_URL)

# Placeholder image URL - using a public image
PLACEHOLDER_IMAGE = "https://images.unsplash.com/photo-1570129477492-45927003d148?w=800&q=80"

def fix_old_images():
    """Replace old image URLs with placeholder"""
    with engine.connect() as conn:
        # Find all properties with old image URLs (from Feb 13-14)
        result = conn.execute(text("""
            SELECT id, image_urls FROM properties 
            WHERE image_urls IS NOT NULL AND array_length(image_urls, 1) > 0
        """))
        
        properties = result.fetchall()
        updated_count = 0
        
        for prop_id, image_urls in properties:
            if image_urls:
                # Check if images are from old Cloud Run ephemeral storage
                old_images = [url for url in image_urls if '/api/v1/images/serve/' in url]
                
                if old_images:
                    print(f"\n🔧 Fixing property {prop_id}")
                    print(f"   Old images: {len(old_images)}")
                    
                    # Replace old image URLs with placeholder
                    new_urls = [PLACEHOLDER_IMAGE] * len(image_urls)
                    
                    # Update in database
                    conn.execute(text("""
                        UPDATE properties 
                        SET image_urls = :new_urls
                        WHERE id = :prop_id
                    """), {"new_urls": new_urls, "prop_id": str(prop_id)})
                    
                    updated_count += 1
                    print(f"   ✅ Updated to placeholder images")
        
        conn.commit()
        print(f"\n✅ Updated {updated_count} properties with placeholder images")
        print(f"📸 Placeholder URL: {PLACEHOLDER_IMAGE}")
        print("\n💡 Note: New images uploaded via the app will use Google Cloud Storage")
        print("   and will display correctly.")

if __name__ == "__main__":
    print("🔄 Fixing old property images...")
    fix_old_images()
