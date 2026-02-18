#!/usr/bin/env python3
"""Initialize test data when the application starts"""

import os
import sys
from datetime import datetime, date

# Add the app directory to the path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

try:
    from app.database import SessionLocal, engine, Base
    from app import models
    from app.auth import get_password_hash
    
    # Create all tables
    print("📦 Creating database tables...")
    Base.metadata.create_all(bind=engine)
    print("✅ Database tables created/verified")
    
    # Create session
    db = SessionLocal()
    
    try:
        # Check if test user already exists
        existing_user = db.query(models.User).filter(
            models.User.email == "user1@test.com"
        ).first()
        
        if existing_user:
            print("✅ Test user already exists (user1@test.com)")
        else:
            # Create test user
            print("👤 Creating test user...")
            test_user = models.User(
                email="user1@test.com",
                first_name="Test",
                last_name="User",
                hashed_password=get_password_hash("1234"),
                address="123 Test Street",
                city="Test City",
                state="TS",
                phone_number="+1234567890",
                date_of_birth=date(1990, 1, 1),
                user_type="Buyer",
                is_active=True,
                is_admin=False,
                email_verified=True,  # Mark as verified so test user can log in
                notifications_enabled=True,
                created_at=datetime.utcnow(),
                updated_at=datetime.utcnow()
            )
            db.add(test_user)
            db.commit()
            print("✅ Test user created: user1@test.com / 1234")
    
    finally:
        db.close()
    
    print("🎉 Database initialization complete!")
    
except Exception as e:
    print(f"❌ Error during database initialization: {e}", file=sys.stderr)
    import traceback
    traceback.print_exc()
    sys.exit(1)
