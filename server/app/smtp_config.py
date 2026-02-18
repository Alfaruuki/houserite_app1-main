"""SMTP Configuration Module"""
import os

def get_smtp_config():
    """Get and sanitize SMTP configuration from environment variables"""
    return {
        'username': os.getenv("SMTP_USERNAME", "").strip(),
        'password': os.getenv("SMTP_PASSWORD", "").strip(),
        'server': os.getenv("SMTP_SERVER", "smtp.gmail.com").strip(),
        'port': int(os.getenv("SMTP_PORT", "587").strip()),
    }

def is_smtp_configured():
    """Check if SMTP is properly configured"""
    config = get_smtp_config()
    return bool(config['username'] and config['password'])
