# test_connection.py
import os
from sqlalchemy import create_engine, text
from dotenv import load_dotenv

load_dotenv()

DATABASE_URL = os.getenv("DATABASE_URL")
print(f"Connecting to: {DATABASE_URL.replace(':@Awesomeen000', ':********')}")

try:
    engine = create_engine(DATABASE_URL)
    with engine.connect() as conn:
        result = conn.execute(text("SELECT version()"))
        print("✅ Database connected successfully!")
        print(f"PostgreSQL version: {result.fetchone()[0]}")
        
        # Also test if our database exists
        result = conn.execute(text("SELECT current_database()"))
        print(f"Current database: {result.fetchone()[0]}")
except Exception as e:
    print(f"❌ Error: {e}")