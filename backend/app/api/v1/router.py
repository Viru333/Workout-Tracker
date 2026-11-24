from fastapi import APIRouter
from app.api.v1.endpoints import auth, exercises, routines, workouts

api_router = APIRouter()

api_router.include_router(auth.router)
api_router.include_router(exercises.router)
api_router.include_router(routines.router)
api_router.include_router(workouts.router)
