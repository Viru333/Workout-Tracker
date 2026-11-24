from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy import text

from app.core.config import settings
from app.api.v1.router import api_router
from app.db.database import engine, SessionLocal
from app.db.seed import seed_exercises
from app.repositories import crud
from app.core.security import get_password_hash
from app.models.models import User

app = FastAPI(
    title=settings.PROJECT_NAME,
    version=settings.VERSION,
    openapi_url=f"{settings.API_V1_STR}/openapi.json",
    docs_url=f"{settings.API_V1_STR}/docs",
    redoc_url=f"{settings.API_V1_STR}/redoc",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(api_router, prefix=settings.API_V1_STR)


@app.get("/health")
def health_check():
    try:
        with engine.connect() as conn:
            conn.execute(text("SELECT 1"))
        return {"status": "healthy", "database": "connected", "version": settings.VERSION}
    except Exception as e:
        return JSONResponse(
            status_code=503,
            content={"status": "unhealthy", "database": "disconnected", "error": str(e)},
        )


@app.on_event("startup")
def startup_event():
    """Seed exercises and create initial admin user on startup."""
    db = SessionLocal()
    try:
        # Seed exercise library
        seed_exercises(db)

        # Create initial admin user if not exists
        existing = crud.get_user_by_email(db, settings.INITIAL_ADMIN_EMAIL)
        if not existing:
            user = User(
                email=settings.INITIAL_ADMIN_EMAIL,
                name=settings.INITIAL_ADMIN_NAME,
                hashed_password=get_password_hash(settings.INITIAL_ADMIN_PASSWORD),
            )
            db.add(user)
            db.commit()
            print(f"[startup] Created initial admin: {settings.INITIAL_ADMIN_EMAIL}")
        else:
            print(f"[startup] Admin user already exists: {settings.INITIAL_ADMIN_EMAIL}")
    except Exception as e:
        print(f"[startup] Error during startup initialization: {e}")
    finally:
        db.close()
