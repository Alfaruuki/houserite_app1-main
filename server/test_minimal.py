# test_minimal.py
import sys
print(f"Python version: {sys.version}")
print(f"Python path: {sys.executable}")

# Test SQLAlchemy import
try:
    from sqlalchemy import create_engine
    print("✓ SQLAlchemy imported successfully")
except ImportError as e:
    print(f"✗ SQLAlchemy import failed: {e}")

# Test psycopg2 import  
try:
    import psycopg2
    print("✓ psycopg2 imported successfully")
except ImportError as e:
    print(f"✗ psycopg2 import failed: {e}")

# Test dotenv import
try:
    from dotenv import load_dotenv
    print("✓ python-dotenv imported successfully")
except ImportError as e:
    print(f"✗ python-dotenv import failed: {e}")