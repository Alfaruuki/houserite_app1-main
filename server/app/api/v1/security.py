from datetime import datetime, timedelta
from typing import Optional
from jose import JWTError, jwt
from passlib.context import CryptContext
from fastapi.security import OAuth2PasswordBearer
from fastapi import Depends, HTTPException, status, Header
from ...database import get_db
from sqlalchemy.orm import Session
from ... import models
from ...auth import SECRET_KEY, ALGORITHM, ACCESS_TOKEN_EXPIRE_MINUTES
import os
from dotenv import load_dotenv

load_dotenv()

# Security - Use pbkdf2 (no byte limit)
pwd_context = CryptContext(schemes=["pbkdf2_sha256"], deprecated="auto")
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="api/v1/auth/login")

print(f"DEBUG: SECRET_KEY loaded from auth.py: {SECRET_KEY is not None}")
print(f"DEBUG: SECRET_KEY value: {SECRET_KEY}")
print(f"DEBUG: ALGORITHM: {ALGORITHM}")
print(f"DEBUG: ACCESS_TOKEN_EXPIRE_MINUTES: {ACCESS_TOKEN_EXPIRE_MINUTES}")


# Dependency to get current user
async def get_current_user(token: str = Depends(oauth2_scheme), db: Session = Depends(get_db)):
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Could not validate credentials",
        headers={"WWW-Authenticate": "Bearer"},
    )
    
    try:
        print(f"DEBUG: Attempting to decode token: {token[:20]}...")
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        print(f"DEBUG: Token decoded successfully. Payload: {payload}")
        user_id: str = payload.get("sub")
        if user_id is None:
            print("DEBUG: No 'sub' in token payload")
            raise credentials_exception
    except JWTError as e:
        print(f"DEBUG: JWTError - {str(e)}")
        raise credentials_exception
    
    user = db.query(models.User).filter(models.User.id == user_id).first()
    print(f"DEBUG: User lookup - Found: {user is not None}, Active: {user.is_active if user else 'N/A'}")
    
    if user is None or not user.is_active:
        print(f"DEBUG: User validation failed - User is None: {user is None}, is_active: {user.is_active if user else 'N/A'}")
        raise credentials_exception
    
    return user


# Optional dependency to get current user (doesn't throw if not authenticated)
async def get_current_user_optional(
    authorization: Optional[str] = Header(None),
    db: Session = Depends(get_db)
) -> Optional[models.User]:
    """Get current user if authenticated, otherwise return None"""
    if authorization is None:
        return None
    
    try:
        # Extract token from "Bearer <token>"
        scheme, token = authorization.split()
        if scheme.lower() != "bearer":
            return None
        
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        user_id: str = payload.get("sub")
        if user_id is None:
            return None
    except (ValueError, JWTError):
        return None
    
    user = db.query(models.User).filter(models.User.id == user_id).first()
    if user is None or not user.is_active:
        return None
    
    return user
