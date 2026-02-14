#!/usr/bin/env python3
import os
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker

load_dotenv()
DATABASE_URL = os.getenv('DATABASE_URL')
engine = create_engine(DATABASE_URL)
db = sessionmaker(bind=engine)()

print("Checking properties...")
result = db.execute(text('SELECT id, title, price, service_charge_percentage, total_price FROM properties ORDER BY created_at DESC LIMIT 3'))
for row in result:
    prop_id, title, price, pct, total = row
    print(f'\nProperty: {title}')
    print(f'  ID: {prop_id}')
    print(f'  Base Price: ₦{price:,.0f}')
    print(f'  Service %: {pct}')
    print(f'  Total Price: ₦{total:,.0f}')

db.close()
