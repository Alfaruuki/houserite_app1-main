#!/usr/bin/env python3
import os
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker

load_dotenv()
DATABASE_URL = os.getenv('DATABASE_URL')
engine = create_engine(DATABASE_URL)
db = sessionmaker(bind=engine)()

print('Current values:')
result = db.execute(text('SELECT id, price, service_charge_percentage, total_price FROM properties WHERE service_charge_percentage > 0 LIMIT 2'))
for row in result:
    print(f'  Price: ₦{row[1]}, Percentage: {row[2]}%, Total: ₦{row[3]}')

print('\nFixing percentages (0.1 → 10, 0.05 → 5)...')
db.execute(text('UPDATE properties SET service_charge_percentage = service_charge_percentage * 100 WHERE service_charge_percentage > 0 AND service_charge_percentage < 1'))

print('Recalculating totals...')
db.execute(text('UPDATE properties SET total_price = price + (price * service_charge_percentage / 100) WHERE service_charge_percentage > 0'))
db.commit()

print('\nAfter fix:')
result = db.execute(text('SELECT id, price, service_charge_percentage, total_price FROM properties WHERE service_charge_percentage > 0 LIMIT 2'))
for row in result:
    print(f'  Price: ₦{row[1]}, Percentage: {row[2]}%, Total: ₦{row[3]}')

db.close()
print('\n✅ Fixed!')
