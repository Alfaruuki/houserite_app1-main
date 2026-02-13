#!/usr/bin/env python3
"""
Migration script to transfer properties from Supabase to PostgreSQL
Usage: python migrate_properties.py
"""

import asyncio
import sys
from typing import List, Dict, Any
from uuid import UUID
import os
from dotenv import load_dotenv

# Import local modules
from app.database import SessionLocal
from app import models

load_dotenv()

# You'll need to install: pip install supabase
try:
    from supabase import create_client, Client
except ImportError:
    print("Error: supabase package not installed. Run: pip install supabase")
    sys.exit(1)


def init_supabase() -> Client:
    """Initialize Supabase client"""
    supabase_url = os.getenv("SUPABASE_URL")
    supabase_key = os.getenv("SUPABASE_KEY")
    
    if not supabase_url or not supabase_key:
        print("Error: SUPABASE_URL and SUPABASE_KEY not set in .env")
        sys.exit(1)
    
    return create_client(supabase_url, supabase_key)


def migrate_properties(dry_run: bool = False):
    """Migrate properties from Supabase to PostgreSQL"""
    
    print("Starting property migration from Supabase to PostgreSQL...")
    
    # Initialize clients
    supabase = init_supabase()
    db = SessionLocal()
    
    try:
        # Fetch all approved properties from Supabase
        print("Fetching properties from Supabase...")
        response = supabase.table("properties").select("*").eq("status", "approved").execute()
        
        if not response.data:
            print("No approved properties found in Supabase")
            return
        
        properties_data = response.data
        print(f"Found {len(properties_data)} properties to migrate")
        
        migrated_count = 0
        skipped_count = 0
        
        # Prepare fallback user if some properties don't have a valid user_id
        fallback_user = db.query(models.User).filter(models.User.is_admin == True).first() or db.query(models.User).first()
        if not fallback_user:
            # Create a placeholder user for migrated properties
            placeholder = models.User(
                email='imported@houserite.local',
                first_name='Imported',
                last_name='User',
                hashed_password='migrated',
                user_type='Agent',
                is_active=False,
                email_verified=True,
            )
            db.add(placeholder)
            db.commit()
            db.refresh(placeholder)
            fallback_user = placeholder

        for prop in properties_data:
            try:
                # Normalize property UID (Supabase may use 'uid' or 'id')
                uid_raw = prop.get("uid") or prop.get("id")
                try:
                    uid_obj = UUID(uid_raw) if uid_raw else uuid.uuid4()
                except Exception:
                    print(f"Warning: invalid property UID '{uid_raw}', generating a new UUID")
                    uid_obj = uuid.uuid4()

                # Check if property already exists
                existing = db.query(models.Property).filter(
                    models.Property.id == uid_obj
                ).first()
                
                if existing:
                    print(f"⊘ Skipping property {uid_raw} - already exists")
                    skipped_count += 1
                    continue
                
                # Calculate total price
                price = float(prop.get("price", 0))
                houserite_charges = float(prop.get("houserite_charges", 0))
                service_charge_percentage = float(prop.get("service_charge_percentage", 0))
                
                total_price = price
                if houserite_charges:
                    total_price += houserite_charges
                if service_charge_percentage:
                    total_price += (price * service_charge_percentage / 100)
                
                # Create new property in PostgreSQL
                # Normalize user_id
                user_id_raw = prop.get("user_id") or prop.get("userId")
                try:
                    user_id_obj = UUID(user_id_raw) if user_id_raw else None
                except Exception:
                    print(f"Warning: invalid user_id '{user_id_raw}' for property {uid_raw}; using fallback user")
                    user_id_obj = None

                # If no valid user_id, use fallback_user
                if user_id_obj is None:
                    user_id_obj = fallback_user.id

                new_property = models.Property(
                    id=uid_obj,
                    user_id=user_id_obj,
                    title=prop.get("title", ""),
                    description=prop.get("description"),
                    location=prop.get("location", ""),
                    listing_type=prop.get("listingType", "Sale"),
                    price=price,
                    status=prop.get("status", "approved"),
                    image_urls=prop.get("image_urls", []),
                    amenities=prop.get("amenities", []),
                    size=prop.get("size"),
                    bedrooms=prop.get("bedrooms"),
                    bathrooms=prop.get("bathrooms"),
                    total_price=total_price,
                    houserite_charges=houserite_charges,
                    service_charge_percentage=service_charge_percentage,
                    views_count=prop.get("views_count", 0),
                )
                
                if not dry_run:
                    db.add(new_property)
                    db.commit()
                    db.refresh(new_property)
                
                print(f"✓ Migrated: {prop.get('title')} (ID: {prop.get('uid')})")
                migrated_count += 1
                
            except Exception as e:
                print(f"✗ Error migrating property {prop.get('uid')}: {str(e)}")
                db.rollback()
                continue
        
        print(f"\nMigration Summary:")
        print(f"  ✓ Migrated: {migrated_count}")
        print(f"  ⊘ Skipped: {skipped_count}")
        print(f"  Total: {migrated_count + skipped_count}")
        
        if dry_run:
            print("\n(DRY RUN - No data was actually saved)")
        
    except Exception as e:
        print(f"Migration failed: {str(e)}")
        sys.exit(1)
    finally:
        db.close()


if __name__ == "__main__":
    # Check for dry-run flag
    dry_run = "--dry-run" in sys.argv or "-d" in sys.argv
    
    if dry_run:
        print("Running in DRY RUN mode - no data will be saved\n")
    
    migrate_properties(dry_run=dry_run)
