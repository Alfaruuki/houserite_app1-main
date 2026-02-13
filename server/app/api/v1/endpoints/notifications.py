"""
Notification endpoints for FCM and push notifications
"""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from uuid import UUID
from typing import Optional

from .... import crud, schemas, models
from ....database import get_db
from ..security import get_current_user
from ....services.notification_service import FirebaseNotificationService

router = APIRouter(prefix="/notifications", tags=["notifications"])


@router.post("/register-token", response_model=dict)
async def register_fcm_token(
    token_data: schemas.FCMTokenRegister,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """
    Register FCM token for the current user
    Enables push notifications for this device
    """
    try:
        # Update user's FCM token
        current_user.fcm_token = token_data.fcm_token
        db.commit()
        db.refresh(current_user)
        
        return {
            "success": True,
            "message": "FCM token registered successfully",
            "token": token_data.fcm_token[:20] + "..."  # Show partial token
        }
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail=f"Error registering token: {str(e)}")


@router.put("/preferences", response_model=schemas.NotificationPreferencesResponse)
async def update_notification_preferences(
    preferences: schemas.NotificationPreferences,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """
    Update notification preferences for the current user
    """
    try:
        current_user.notifications_enabled = preferences.notifications_enabled
        current_user.property_alerts_enabled = preferences.property_alerts_enabled
        current_user.message_alerts_enabled = preferences.message_alerts_enabled
        current_user.newsletter_enabled = preferences.newsletter_enabled
        
        db.commit()
        db.refresh(current_user)
        
        return schemas.NotificationPreferencesResponse(
            notifications_enabled=current_user.notifications_enabled,
            property_alerts_enabled=current_user.property_alerts_enabled,
            message_alerts_enabled=current_user.message_alerts_enabled,
            newsletter_enabled=current_user.newsletter_enabled,
        )
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=500, detail=f"Error updating preferences: {str(e)}")


@router.get("/preferences", response_model=schemas.NotificationPreferencesResponse)
async def get_notification_preferences(
    current_user: models.User = Depends(get_current_user),
):
    """
    Get notification preferences for the current user
    """
    return schemas.NotificationPreferencesResponse(
        notifications_enabled=current_user.notifications_enabled,
        property_alerts_enabled=current_user.property_alerts_enabled,
        message_alerts_enabled=current_user.message_alerts_enabled,
        newsletter_enabled=current_user.newsletter_enabled,
    )


@router.post("/send", response_model=dict)
async def send_notification(
    notification: schemas.SendNotificationRequest,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """
    Send notification to a specific user (Admin only)
    
    Notification types: property_alert, message_alert, newsletter, admin_alert
    """
    if not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Admin access required")
    
    try:
        # Get target user
        target_user = db.query(models.User).filter(models.User.id == notification.user_id).first()
        if not target_user:
            raise HTTPException(status_code=404, detail="User not found")
        
        # Check if user has FCM token
        if not target_user.fcm_token:
            raise HTTPException(status_code=400, detail="User has not registered FCM token")
        
        # Check notification preferences
        if not target_user.notifications_enabled:
            raise HTTPException(status_code=400, detail="User has notifications disabled")
        
        # Check specific notification type preferences
        if notification.notification_type == "property_alert" and not target_user.property_alerts_enabled:
            raise HTTPException(status_code=400, detail="User has property alerts disabled")
        
        if notification.notification_type == "message_alert" and not target_user.message_alerts_enabled:
            raise HTTPException(status_code=400, detail="User has message alerts disabled")
        
        if notification.notification_type == "newsletter" and not target_user.newsletter_enabled:
            raise HTTPException(status_code=400, detail="User has newsletter disabled")
        
        # Send notification
        success = FirebaseNotificationService.send_notification(
            fcm_token=target_user.fcm_token,
            title=notification.title,
            body=notification.body,
            notification_type=notification.notification_type,
            data=notification.data,
        )
        
        if not success:
            raise HTTPException(status_code=500, detail="Failed to send notification")
        
        return {
            "success": True,
            "message": "Notification sent successfully",
            "user_id": str(target_user.id),
        }
    
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error sending notification: {str(e)}")


@router.post("/broadcast", response_model=dict)
async def send_broadcast_notification(
    notification: schemas.BroadcastNotificationRequest,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """
    Send broadcast notification to all users with that notification type enabled (Admin only)
    
    Notification types: newsletter, system_alert
    """
    if not current_user.is_admin:
        raise HTTPException(status_code=403, detail="Admin access required")
    
    try:
        # Get users based on notification type
        if notification.notification_type == "newsletter":
            users = db.query(models.User).filter(
                models.User.newsletter_enabled == True,
                models.User.notifications_enabled == True,
                models.User.fcm_token != None,
            ).all()
        elif notification.notification_type == "system_alert":
            # System alerts go to all admins
            users = db.query(models.User).filter(
                models.User.is_admin == True,
                models.User.notifications_enabled == True,
                models.User.fcm_token != None,
            ).all()
        else:
            raise HTTPException(status_code=400, detail="Invalid notification type")
        
        if not users:
            return {
                "success": True,
                "message": "No users to notify",
                "sent_count": 0,
            }
        
        # Get FCM tokens
        tokens = [user.fcm_token for user in users if user.fcm_token]
        
        if not tokens:
            return {
                "success": True,
                "message": "No valid FCM tokens found",
                "sent_count": 0,
            }
        
        # Send multicast notification
        result = FirebaseNotificationService.send_multicast(
            tokens=tokens,
            title=notification.title,
            body=notification.body,
            notification_type=notification.notification_type,
            data=notification.data,
        )
        
        return {
            "success": True,
            "message": f"Broadcast notification sent",
            "total_users": len(users),
            "sent_count": result["success_count"],
            "failed_count": result["failure_count"],
        }
    
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error sending broadcast: {str(e)}")


@router.post("/test", response_model=dict)
async def send_test_notification(
    title: str = Query("Test Notification", description="Notification title"),
    body: str = Query("This is a test notification", description="Notification body"),
    current_user: models.User = Depends(get_current_user),
):
    """
    Send a test notification to the current user
    Useful for debugging and testing notification settings
    """
    if not current_user.fcm_token:
        raise HTTPException(status_code=400, detail="FCM token not registered")
    
    try:
        success = FirebaseNotificationService.send_notification(
            fcm_token=current_user.fcm_token,
            title=title,
            body=body,
            notification_type="test",
            data={"test": "true"},
        )
        
        if not success:
            raise HTTPException(status_code=500, detail="Failed to send test notification")
        
        return {
            "success": True,
            "message": "Test notification sent successfully",
        }
    
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error sending test notification: {str(e)}")
