"""
Firebase Cloud Messaging Service
Handles sending push notifications to users
"""
import os
import json
from typing import Optional, Dict, List
from dotenv import load_dotenv
import firebase_admin
from firebase_admin import credentials, messaging

load_dotenv()

# Firebase credentials path
FIREBASE_CREDENTIALS_PATH = os.getenv("FIREBASE_CREDENTIALS_PATH", "firebase-adminsdk.json")

class FirebaseNotificationService:
    """Service for sending FCM notifications"""
    
    _initialized = False
    
    @classmethod
    def initialize(cls) -> bool:
        """Initialize Firebase Admin SDK"""
        if cls._initialized:
            return True
        
        try:
            if not os.path.exists(FIREBASE_CREDENTIALS_PATH):
                print(f"⚠️ Firebase credentials not found at {FIREBASE_CREDENTIALS_PATH}")
                print("Notifications will not be sent. Please configure Firebase credentials.")
                return False
            
            credentials_obj = credentials.Certificate(FIREBASE_CREDENTIALS_PATH)
            firebase_admin.initialize_app(credentials_obj)
            cls._initialized = True
            print("✅ Firebase Admin SDK initialized")
            return True
        except Exception as e:
            print(f"❌ Error initializing Firebase: {e}")
            return False
    
    @classmethod
    def send_notification(
        cls,
        fcm_token: str,
        title: str,
        body: str,
        notification_type: str = "default",
        data: Optional[Dict[str, str]] = None,
    ) -> bool:
        """
        Send a notification to a specific device using FCM token
        
        Args:
            fcm_token: Device FCM token
            title: Notification title
            body: Notification body/message
            notification_type: Type of notification (property_alert, message_alert, etc)
            data: Additional data payload
        
        Returns:
            True if sent successfully, False otherwise
        """
        if not cls._initialized:
            cls.initialize()
        
        if not cls._initialized:
            print("Firebase not initialized, notification not sent")
            return False
        
        try:
            # Prepare data payload
            message_data = data or {}
            message_data['type'] = notification_type
            
            # Create message
            message = messaging.Message(
                notification=messaging.Notification(
                    title=title,
                    body=body,
                ),
                data=message_data,
                token=fcm_token,
            )
            
            # Send message
            response = messaging.send(message)
            print(f"✅ Notification sent: {response}")
            return True
        
        except Exception as e:
            print(f"❌ Error sending notification: {e}")
            return False
    
    @classmethod
    def send_multicast(
        cls,
        tokens: List[str],
        title: str,
        body: str,
        notification_type: str = "default",
        data: Optional[Dict[str, str]] = None,
    ) -> Dict[str, int]:
        """
        Send notification to multiple devices
        
        Args:
            tokens: List of FCM tokens
            title: Notification title
            body: Notification body
            notification_type: Type of notification
            data: Additional data payload
        
        Returns:
            Dict with success_count and failure_count
        """
        if not cls._initialized:
            cls.initialize()
        
        if not cls._initialized:
            return {"success_count": 0, "failure_count": len(tokens)}
        
        try:
            message_data = data or {}
            message_data['type'] = notification_type
            
            message = messaging.MulticastMessage(
                notification=messaging.Notification(
                    title=title,
                    body=body,
                ),
                data=message_data,
                tokens=tokens,
            )
            
            response = messaging.send_multicast(message)
            print(f"✅ Multicast sent: {response.success} successful, {response.failure_count} failed")
            
            return {
                "success_count": response.success,
                "failure_count": response.failure_count,
            }
        
        except Exception as e:
            print(f"❌ Error sending multicast: {e}")
            return {"success_count": 0, "failure_count": len(tokens)}
    
    @classmethod
    def send_to_topic(
        cls,
        topic: str,
        title: str,
        body: str,
        notification_type: str = "default",
        data: Optional[Dict[str, str]] = None,
    ) -> bool:
        """
        Send notification to all users subscribed to a topic
        
        Args:
            topic: Topic name (e.g., 'newsletter', 'admin_alerts')
            title: Notification title
            body: Notification body
            notification_type: Type of notification
            data: Additional data payload
        
        Returns:
            True if sent successfully
        """
        if not cls._initialized:
            cls.initialize()
        
        if not cls._initialized:
            return False
        
        try:
            message_data = data or {}
            message_data['type'] = notification_type
            
            message = messaging.Message(
                notification=messaging.Notification(
                    title=title,
                    body=body,
                ),
                data=message_data,
                topic=topic,
            )
            
            response = messaging.send(message)
            print(f"✅ Topic notification sent to '{topic}': {response}")
            return True
        
        except Exception as e:
            print(f"❌ Error sending topic notification: {e}")
            return False

# Initialize on import
FirebaseNotificationService.initialize()
