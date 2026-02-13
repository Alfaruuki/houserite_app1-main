"""
Migration script to add notification-related columns to users table
Adds: fcm_token, notifications_enabled, property_alerts_enabled, 
      message_alerts_enabled, newsletter_enabled
"""
import os
from sqlalchemy import text
from app.database import engine

def add_notification_columns():
    with engine.connect() as connection:
        try:
            # Add fcm_token column
            try:
                connection.execute(text("""
                    ALTER TABLE users 
                    ADD COLUMN fcm_token VARCHAR;
                """))
                print("✅ Successfully added fcm_token column")
            except Exception as e:
                if "already exists" in str(e):
                    print("ℹ️ Column fcm_token already exists")
                else:
                    raise
            
            # Add notifications_enabled column
            try:
                connection.execute(text("""
                    ALTER TABLE users 
                    ADD COLUMN notifications_enabled BOOLEAN DEFAULT TRUE;
                """))
                print("✅ Successfully added notifications_enabled column")
            except Exception as e:
                if "already exists" in str(e):
                    print("ℹ️ Column notifications_enabled already exists")
                else:
                    raise
            
            # Add property_alerts_enabled column
            try:
                connection.execute(text("""
                    ALTER TABLE users 
                    ADD COLUMN property_alerts_enabled BOOLEAN DEFAULT TRUE;
                """))
                print("✅ Successfully added property_alerts_enabled column")
            except Exception as e:
                if "already exists" in str(e):
                    print("ℹ️ Column property_alerts_enabled already exists")
                else:
                    raise
            
            # Add message_alerts_enabled column
            try:
                connection.execute(text("""
                    ALTER TABLE users 
                    ADD COLUMN message_alerts_enabled BOOLEAN DEFAULT TRUE;
                """))
                print("✅ Successfully added message_alerts_enabled column")
            except Exception as e:
                if "already exists" in str(e):
                    print("ℹ️ Column message_alerts_enabled already exists")
                else:
                    raise
            
            # Add newsletter_enabled column
            try:
                connection.execute(text("""
                    ALTER TABLE users 
                    ADD COLUMN newsletter_enabled BOOLEAN DEFAULT FALSE;
                """))
                print("✅ Successfully added newsletter_enabled column")
            except Exception as e:
                if "already exists" in str(e):
                    print("ℹ️ Column newsletter_enabled already exists")
                else:
                    raise
            
            connection.commit()
            print("\n✅ All notification columns have been successfully added to the users table!")
            
        except Exception as e:
            connection.rollback()
            print(f"❌ Error: {e}")
            raise

if __name__ == "__main__":
    add_notification_columns()
