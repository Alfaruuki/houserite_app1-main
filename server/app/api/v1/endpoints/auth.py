from fastapi import APIRouter, Depends, HTTPException, status, BackgroundTasks
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.orm import Session
from typing import Any
import random
import string
from datetime import timedelta

from app import models, schemas, auth
from app.database import get_db
from app.auth import create_access_token, get_password_hash, verify_password
from app.auth import jwt, SECRET_KEY, ALGORITHM
from app.smtp_config import get_smtp_config, is_smtp_configured
import os
import smtplib
from email.message import EmailMessage

router = APIRouter()

# Store OTPs temporarily (use Redis in production)
temp_otp_store = {}

# Generate 6-digit OTP
def generate_otp():
    return ''.join(random.choices(string.digits, k=6))

# DEBUG ENDPOINT: Check SMTP configuration
@router.get("/debug/smtp-config")
async def debug_smtp_config():
    """Debug endpoint to check if SMTP is configured"""
    config = get_smtp_config()
    
    return {
        "SMTP_USERNAME": config['username'] or "NOT SET",
        "SMTP_PASSWORD": "***" if config['password'] else "NOT SET",
        "SMTP_SERVER": config['server'],
        "SMTP_PORT": config['port'],
        "status": "configured" if is_smtp_configured() else "NOT CONFIGURED"
    }

# DEBUG ENDPOINT: Test SMTP connection and send test email
@router.get("/debug/test-smtp-email")
async def test_smtp_email(to_email: str = ""):
    """Test endpoint to verify SMTP can send emails"""
    if not to_email:
        return {"error": "Please provide 'to_email' query parameter", "status": "failed"}
    
    config = get_smtp_config()
    
    if not is_smtp_configured():
        return {
            "error": "SMTP not configured",
            "SMTP_USERNAME": config['username'] or "NOT SET",
            "SMTP_PASSWORD": "NOT SET" if not config['password'] else "***",
            "status": "failed"
        }
    
    try:
        print(f"🧪 Testing SMTP connection to {config['server']}:{config['port']}")
        
        msg = EmailMessage()
        msg["Subject"] = "🧪 Houserite SMTP Test Email"
        msg["From"] = config['username']
        msg["To"] = to_email
        msg.set_content("This is a test email from Houserite API to verify SMTP configuration is working correctly.")
        
        with smtplib.SMTP(config['server'], config['port']) as server:
            server.starttls()
            server.login(config['username'], config['password'])
            server.send_message(msg)
        
        print(f"✅ Test email sent successfully to {to_email}")
        return {
            "status": "success",
            "message": f"Test email sent to {to_email}",
            "SMTP_SERVER": config['server'],
            "SMTP_PORT": config['port']
        }
    except Exception as e:
        error_msg = str(e)
        print(f"❌ SMTP test failed: {error_msg}")
        return {
            "status": "failed",
            "error": error_msg,
            "SMTP_SERVER": config['server'],
            "SMTP_PORT": config['port'],
            "details": "Check your SMTP credentials and Gmail app password"
        }

# 1️⃣ SIGNUP ENDPOINT
@router.post("/signup", response_model=schemas.UserResponse, status_code=status.HTTP_201_CREATED)
async def signup(user_data: schemas.UserCreate, db: Session = Depends(get_db)):
    try:
        # Check if user exists
        existing_user = db.query(models.User).filter(models.User.email == user_data.email).first()
        if existing_user:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Email already registered"
            )
        
        # Create new user
        hashed_password = get_password_hash(user_data.password)
        db_user = models.User(
            email=user_data.email,
            first_name=user_data.first_name,
            last_name=user_data.last_name,
            hashed_password=hashed_password,
            address=user_data.address,
            city=user_data.city,
            state=user_data.state,
            phone_number=user_data.phone_number,
            date_of_birth=user_data.date_of_birth,
            user_type=user_data.user_type,
            is_admin=False,  # Default
            is_active=True,  # Explicitly set to active
            email_verified=False
        )
        
        db.add(db_user)
        db.commit()
        db.refresh(db_user)
        
        # Generate OTP for email verification
        from datetime import datetime
        otp_code = generate_otp()
        db_user.otp_code = otp_code
        db_user.otp_created_at = datetime.utcnow()
        db.commit()
        db.refresh(db_user)
        
        # Send OTP via email (non-blocking, don't fail signup if email fails)
        def send_signup_otp_email(to_email: str, otp: str):
            config = get_smtp_config()
            
            if not is_smtp_configured():
                print(f"❌ SMTP NOT CONFIGURED - Email not sent to {to_email}")
                print(f"   SMTP_USERNAME: {config['username']}")
                print(f"   SMTP_PASSWORD: {'SET' if config['password'] else 'NOT SET'}")
                print(f"   SMTP_SERVER: {config['server']}")
                print(f"   SMTP_PORT: {config['port']}")
                return
            
            try:
                print(f"📧 Attempting to send OTP email to {to_email}")
                print(f"   Using SMTP server: {config['server']}:{config['port']}")
                print(f"   From: {config['username']}")
                
                msg = EmailMessage()
                msg["Subject"] = "Verify your Houserite Account"
                msg["From"] = config['username']
                msg["To"] = to_email
                
                email_body = f"""
Hello {user_data.first_name},

Welcome to Houserite! 

Your email verification code is: {otp}

This code will expire in 10 minutes.

Please enter this code in the app to verify your email and complete your registration.

If you didn't create this account, please ignore this email.

Best regards,
Houserite Team
                """
                
                msg.set_content(email_body)
                
                with smtplib.SMTP(config['server'], config['port']) as server:
                    server.starttls()
                    server.login(config['username'], config['password'])
                    server.send_message(msg)
                
                print(f"✅ Signup verification email sent to {to_email}")
            except Exception as e:
                print(f"❌ Error sending signup verification email to {to_email}: {e}")
                import traceback
                traceback.print_exc()
                # Don't raise - let signup succeed even if email fails
        
        try:
            send_signup_otp_email(user_data.email, otp_code)
        except Exception as e:
            print(f"Warning: Email sending failed: {e}")
        
        print(f"Signup OTP for {user_data.email}: {otp_code}")
        
        return db_user
    
    except HTTPException:
        raise
    except Exception as e:
        print(f"Signup error: {e}")
        import traceback
        traceback.print_exc()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Signup failed: {str(e)}"
        )

    
    return db_user

# 1.1️⃣ RESEND SIGNUP OTP
@router.post("/resend-signup-otp")
async def resend_signup_otp(request: schemas.ResendOTPRequest, db: Session = Depends(get_db)):
    """Resend signup OTP to email"""
    from datetime import datetime
    
    # Find user by email
    user = db.query(models.User).filter(models.User.email == request.email).first()
    
    if not user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="User not found"
        )
    
    # If user is already verified, no need to send OTP
    if user.email_verified:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Email is already verified"
        )
    
    # Generate new OTP for email verification
    otp_code = generate_otp()
    user.otp_code = otp_code
    user.otp_created_at = datetime.utcnow()
    db.commit()
    db.refresh(user)
    
    # Send OTP via email
    def send_signup_otp_email(to_email: str, first_name: str, otp: str):
        config = get_smtp_config()
        
        if not is_smtp_configured():
            print(f"❌ SMTP not configured; skipping email send for {to_email}")
            return
        
        try:
            print(f"📧 Resending OTP email to {to_email}")
            msg = EmailMessage()
            msg["Subject"] = "Verify your Houserite Account"
            msg["From"] = config['username']
            msg["To"] = to_email
            
            email_body = f"""
Hello {first_name},

Your email verification code is: {otp}

This code will expire in 10 minutes.

Please enter this code in the app to verify your email and complete your registration.

If you didn't request this code, please ignore this email.

Best regards,
Houserite Team
            """
            
            msg.set_content(email_body)
            
            with smtplib.SMTP(config['server'], config['port']) as server:
                server.starttls()
                server.login(config['username'], config['password'])
                server.send_message(msg)
            
            print(f"✅ Signup verification email resent to {to_email}")
        except Exception as e:
            print(f"❌ Error sending signup verification email: {e}")
            import traceback
            traceback.print_exc()
    
    send_signup_otp_email(user.email, user.first_name, otp_code)
    print(f"Resend signup OTP for {user.email}: {otp_code}")
    
    return {"message": "Verification code sent to your email"}

# 1.5️⃣ VERIFY SIGNUP OTP
@router.post("/verify-signup-otp")
async def verify_signup_otp(request: schemas.VerifyOTPRequest, db: Session = Depends(get_db)):
    """Verify signup OTP and return verification token"""
    from datetime import datetime, timedelta
    
    # Find user by email
    user = db.query(models.User).filter(models.User.email == request.email).first()
    
    if not user or not user.otp_code:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired OTP"
        )
    
    # Check if OTP matches
    if user.otp_code != request.otp_code:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired OTP"
        )
    
    # Check if OTP expired (10 minutes)
    if user.otp_created_at and (datetime.utcnow() - user.otp_created_at) > timedelta(minutes=10):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired OTP"
        )
    
    # Create a verification token (valid for 24 hours)
    verification_token = create_access_token(
        data={"sub": str(user.id), "purpose": "email_verification"},
        expires_delta=timedelta(hours=24)
    )
    
    # Clear OTP after successful verification
    user.otp_code = None
    user.otp_created_at = None
    db.commit()
    
    return {"verification_token": verification_token}


# 1.6️⃣ COMPLETE EMAIL VERIFICATION (after OTP verified)
@router.post("/complete-signup-verification")
async def complete_signup_verification(
    request: schemas.CompleteSignupVerificationRequest,
    db: Session = Depends(get_db)
):
    """Mark email as verified after OTP verification"""
    try:
        # Decode and verify the verification token
        payload = jwt.decode(request.verification_token, SECRET_KEY, algorithms=[ALGORITHM])
        user_id = payload.get("sub")
        purpose = payload.get("purpose")
        
        if purpose != "email_verification":
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid token purpose"
            )
        
        # Mark user as verified
        user = db.query(models.User).filter(models.User.id == user_id).first()
        if not user:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="User not found"
            )
        
        user.email_verified = True
        db.commit()
        
        return {"message": "Email verified successfully"}
        
    except jwt.JWTError:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired token"
        )

# 2️⃣ LOGIN ENDPOINT
@router.post("/login", response_model=schemas.Token)
async def login(
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: Session = Depends(get_db)
):
    # Find user
    user = db.query(models.User).filter(models.User.email == form_data.username).first()
    
    # Check user exists and password matches
    if not user or not verify_password(form_data.password, user.hashed_password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect email or password",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    # Check if user is active
    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Inactive user"
        )
    
    # Check if email is verified
    if not user.email_verified:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Please verify your email before logging in"
        )
    
    # Create access token
    access_token_expires = timedelta(minutes=auth.ACCESS_TOKEN_EXPIRE_MINUTES)
    access_token = auth.create_access_token(
        data={"sub": str(user.id)},
        expires_delta=access_token_expires
    )
    
    # Create refresh token
    refresh_token_expires = timedelta(days=auth.REFRESH_TOKEN_EXPIRE_DAYS)
    refresh_token = auth.create_refresh_token(
        data={"sub": str(user.id)},
        expires_delta=refresh_token_expires
    )
    
    # Store refresh token in database
    user.refresh_token = refresh_token
    db.commit()
    
    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token_type": "bearer",
        "user_type": user.user_type,
        "is_admin": user.is_admin
    }


# REFRESH TOKEN ENDPOINT
@router.post("/refresh", response_model=schemas.Token)
async def refresh_token(
    request: schemas.RefreshTokenRequest,
    db: Session = Depends(get_db)
):
    """Refresh an access token using a refresh token"""
    try:
        # Verify refresh token
        payload = jwt.decode(request.refresh_token, auth.SECRET_KEY, algorithms=[auth.ALGORITHM])
        user_id: str = payload.get("sub")
        if user_id is None:
            raise HTTPException(
                status_code=status.HTTP_401_UNAUTHORIZED,
                detail="Invalid refresh token"
            )
    except JWTError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired refresh token"
        )
    
    # Get user and verify refresh token matches
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if not user or user.refresh_token != request.refresh_token:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid refresh token"
        )
    
    # Create new access token
    access_token_expires = timedelta(minutes=auth.ACCESS_TOKEN_EXPIRE_MINUTES)
    new_access_token = auth.create_access_token(
        data={"sub": str(user.id)},
        expires_delta=access_token_expires
    )
    
    return {
        "access_token": new_access_token,
        "token_type": "bearer",
        "user_type": user.user_type,
        "is_admin": user.is_admin
    }

# 3️⃣ FORGOT PASSWORD (Request OTP)
@router.post("/forgot-password")
async def forgot_password(
    request: schemas.ForgotPasswordRequest,
    background_tasks: BackgroundTasks,
    db: Session = Depends(get_db)
):
    # Check if user exists
    user = db.query(models.User).filter(models.User.email == request.email).first()
    if not user:
        # Don't reveal if user exists for security
        return {"message": "If your email exists, you'll receive a password reset code"}
    
    # Generate OTP
    otp_code = generate_otp()
    
    # Store OTP temporarily (expires in 10 minutes)
    temp_otp_store[request.email] = {
        "otp": otp_code,
        "user_id": str(user.id)
    }
    
    # Send OTP via email in background
    background_tasks.add_task(send_otp_email, request.email, otp_code)
    print(f"OTP for {request.email}: {otp_code}")
    
    return {"message": "Password reset code sent to your email"}


def send_otp_email(to_email: str, otp_code: str):
    """Send OTP code via email"""
    config = get_smtp_config()
    
    if not is_smtp_configured():
        print(f"❌ SMTP not configured; skipping email send for {to_email}")
        return
    
    try:
        print(f"📧 Sending password reset OTP email to {to_email}")
        msg = EmailMessage()
        msg["Subject"] = "Houserite - Password Reset Code"
        msg["From"] = config['username']
        msg["To"] = to_email
        
        email_body = f"""
Hello,

You requested a password reset for your Houserite account.

Your verification code is: {otp_code}

This code will expire in 10 minutes.

If you didn't request this, please ignore this email.

Best regards,
Houserite Team
        """
        
        msg.set_content(email_body)
        
        with smtplib.SMTP(config['server'], config['port']) as server:
            server.starttls()
            server.login(config['username'], config['password'])
            server.send_message(msg)
        
        print(f"✅ Password reset email sent successfully to {to_email}")
    except Exception as e:
        print(f"❌ Error sending OTP email to {to_email}: {e}")
        import traceback
        traceback.print_exc()

# 4️⃣ VERIFY OTP
@router.post("/verify-otp")
async def verify_otp(request: schemas.VerifyOTPRequest):
    stored_data = temp_otp_store.get(request.email)
    
    if not stored_data or stored_data["otp"] != request.otp_code:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired OTP"
        )
    
    # Create a reset token (valid for 15 minutes)
    reset_token = create_access_token(
        data={"sub": stored_data["user_id"], "purpose": "password_reset"},
        expires_delta=timedelta(minutes=15)
    )
    
    # Clear OTP after successful verification
    temp_otp_store.pop(request.email, None)
    
    return {"reset_token": reset_token}

# 5️⃣ RESET PASSWORD
@router.post("/reset-password")
async def reset_password(request: schemas.ResetPasswordRequest, db: Session = Depends(get_db)):
    try:
        # Decode and verify reset token
        from app.auth import jwt, SECRET_KEY, ALGORITHM
        payload = jwt.decode(request.token, SECRET_KEY, algorithms=[ALGORITHM])
        user_id = payload.get("sub")
        purpose = payload.get("purpose")
        
        if purpose != "password_reset":
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid token purpose"
            )
        
        # Update password
        user = db.query(models.User).filter(models.User.id == user_id).first()
        if not user:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="User not found"
            )
        
        user.hashed_password = get_password_hash(request.new_password)
        db.commit()
        
        return {"message": "Password updated successfully"}
        
    except jwt.JWTError:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Invalid or expired token"
        )


    # 6️⃣ EMAIL VERIFICATION
    @router.get("/verify")
    async def verify_email(token: str, db: Session = Depends(get_db)):
        try:
            payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
            user_id = payload.get("sub")
            purpose = payload.get("purpose")
            if purpose != "verify_email":
                raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid token purpose")

            user = db.query(models.User).filter(models.User.id == user_id).first()
            if not user:
                raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

            user.email_verified = True
            db.commit()

            return {"message": "Email verified successfully"}
        except jwt.JWTError:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid or expired token")


# GET CURRENT USER PROFILE
@router.get("/me", response_model=schemas.UserResponse)
async def get_current_user_profile(
    current_user: models.User = Depends(auth.get_current_user),
):
    """Get current logged-in user profile"""
    return current_user


# UPDATE PROFILE PICTURE
@router.put("/me/profile-picture")
async def update_profile_picture(
    picture_data: dict,
    current_user: models.User = Depends(auth.get_current_user),
    db: Session = Depends(get_db),
):
    """Update user's profile picture URL"""
    try:
        picture_url = picture_data.get("picture_url")
        if not picture_url:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="picture_url is required")
        
        current_user.profile_picture_url = picture_url
        db.commit()
        db.refresh(current_user)
        return {"message": "Profile picture updated successfully", "profile_picture_url": picture_url}
    except Exception as e:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))