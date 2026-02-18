from sqlalchemy import create_engine, event
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker
import os
from dotenv import load_dotenv

# Load .env file if it exists, but environment variables take precedence
load_dotenv(override=False)

# Prefer environment variable, fall back to .env file
SQLALCHEMY_DATABASE_URL = os.getenv("DATABASE_URL", "postgresql://postgres:Awesomeen000@localhost:5433/houseriteapp")

# Sanitize DATABASE_URL by stripping whitespace from the database name
# This fixes issues where the environment variable might have trailing spaces
# e.g., "postgresql://user:pass@host:port/railway " -> "postgresql://user:pass@host:port/railway"
if SQLALCHEMY_DATABASE_URL:
    parts = SQLALCHEMY_DATABASE_URL.rsplit('/', 1)
    if len(parts) == 2:
        SQLALCHEMY_DATABASE_URL = parts[0] + '/' + parts[1].strip()

# Add pool pre-ping and other resilience settings
engine = create_engine(
    SQLALCHEMY_DATABASE_URL,
    pool_pre_ping=True,  # Check connection validity before using
    pool_recycle=3600,   # Recycle connections every hour
    connect_args={
        "connect_timeout": 5,  # Connection timeout
        "keepalives": 1,
        "keepalives_idle": 30,
    }
)

# Set search_path to public schema for Neon compatibility
@event.listens_for(engine, "connect")
def set_search_path(dbapi_conn, connection_record):
    with dbapi_conn.cursor() as cursor:
        cursor.execute("SET search_path TO public")
    dbapi_conn.commit()

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)

Base = declarative_base()

# Dependency to get DB session
def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()