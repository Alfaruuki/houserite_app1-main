#!/usr/bin/env python3
import os
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker

load_dotenv()
DATABASE_URL = os.getenv('DATABASE_URL')
engine = create_engine(DATABASE_URL)
db = sessionmaker(bind=engine)()

print("Checking all properties with charges...")
result = db.execute(text('''
    SELECT id, title, price, service_charge_percentage, houserite_charges, total_price 
    FROM properties 
    WHERE service_charge_percentage > 0 OR houserite_charges > 0
    ORDER BY created_at DESC
'''))

count = 0
for row in result:
    prop_id, title, price, pct, house, total = row
    
    # Check if percentage looks wrong (decimal format like 0.1)
    is_decimal_format = pct is not None and pct > 0 and pct < 1
    
    # Calculate what total SHOULD be
    if pct and pct > 0:
        expected_total = price + (price * pct / 100)
    elif house and house > 0:
        expected_total = price + house
    else:
        expected_total = price
    
    is_wrong = abs(total - expected_total) > 0.01 if total else False
    
    count += 1
    status = "❌ WRONG" if is_wrong or is_decimal_format else "✅ OK"
    print(f"\n{status} Property {count}: {title}")
    print(f"   Base Price: ₦{price:,.0f}")
    print(f"   Service %: {pct}")
    print(f"   Stored Total: ₦{total:,.0f}")
    print(f"   Expected Total: ₦{expected_total:,.0f}")
    
    if is_decimal_format:
        print(f"   ⚠️  Percentage is in decimal format (0.1 instead of 10)")

db.close()
