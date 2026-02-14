#!/usr/bin/env python3
"""
Migration script to fix service charge calculation for existing properties
"""
import os
import sys
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker

# Load environment variables
load_dotenv()

# Get database URL
DATABASE_URL = os.getenv("DATABASE_URL")

if not DATABASE_URL:
    print("ERROR: DATABASE_URL not set in environment")
    sys.exit(1)

print(f"Connecting to database...")
engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(bind=engine)
db = SessionLocal()

try:
    # Get all properties
    result = db.execute(text("""
        SELECT id, price, service_charge_percentage, houserite_charges, total_price
        FROM properties
        WHERE service_charge_percentage > 0 OR houserite_charges > 0
        ORDER BY created_at DESC
        LIMIT 50
    """))
    
    properties = result.fetchall()
    print(f"\nFound {len(properties)} properties with charges\n")
    
    # Display first 10 for verification
    for idx, prop in enumerate(properties[:10]):
        prop_id, price, service_pct, houserite, old_total = prop
        
        # Recalculate total_price using only service_charge_percentage
        if service_pct and service_pct > 0:
            new_total = price + (price * service_pct / 100)
        elif houserite and houserite > 0:
            new_total = price + houserite
        else:
            new_total = price
        
        print(f"Property {idx + 1}:")
        print(f"  ID: {prop_id}")
        print(f"  Base Price: ₦{price:,.2f}")
        print(f"  Service Charge %: {service_pct}%")
        print(f"  Houserite Charges: ₦{houserite:,.2f}")
        print(f"  OLD Total: ₦{old_total:,.2f}")
        print(f"  NEW Total: ₦{new_total:,.2f}")
        print()
    
    # Ask for confirmation
    confirm = input("Update all properties with corrected total_price? (yes/no): ")
    
    if confirm.lower() == 'yes':
        updated_count = 0
        for prop in properties:
            prop_id, price, service_pct, houserite, old_total = prop
            
            # Recalculate total_price using only service_charge_percentage
            if service_pct and service_pct > 0:
                new_total = price + (price * service_pct / 100)
            elif houserite and houserite > 0:
                new_total = price + houserite
            else:
                new_total = price
            
            # Update the property
            db.execute(text("""
                UPDATE properties
                SET total_price = :new_total
                WHERE id = :prop_id
            """), {"new_total": new_total, "prop_id": str(prop_id)})
            
            updated_count += 1
        
        db.commit()
        print(f"\n✅ Updated {updated_count} properties")
    else:
        print("\nCancelled - no changes made")

except Exception as e:
    print(f"ERROR: {str(e)}")
    db.rollback()
    sys.exit(1)
finally:
    db.close()
