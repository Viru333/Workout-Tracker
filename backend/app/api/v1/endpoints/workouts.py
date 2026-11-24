from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.orm import Session
from typing import List, Optional
import uuid

from app.db.database import get_db
from app.api.deps import get_current_user
from app.repositories import crud
from app.schemas.schemas import (
    WorkoutSessionStart, WorkoutSessionResponse, WorkoutSessionSummary,
    WorkoutExerciseCreate, WorkoutExerciseResponse,
    ExerciseSetCreate, ExerciseSetUpdate, ExerciseSetResponse,
    DashboardResponse, WeeklyActivity,
    ExerciseProgressResponse, ExerciseSetHistory,
)
from app.models.models import User

router = APIRouter(prefix="/workouts", tags=["Workouts"])


@router.post("/start", response_model=WorkoutSessionResponse, status_code=status.HTTP_201_CREATED)
def start_workout(
    data: WorkoutSessionStart,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    try:
        session = crud.start_workout(db, current_user.id, data)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail=str(e))
    return session


@router.get("/active", response_model=Optional[WorkoutSessionResponse])
def get_active_workout(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return crud.get_active_session(db, current_user.id)


@router.get("/history", response_model=List[WorkoutSessionSummary])
def get_workout_history(
    skip: int = Query(0, ge=0),
    limit: int = Query(20, ge=1, le=100),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    sessions = crud.get_completed_sessions(db, current_user.id, skip=skip, limit=limit)
    result = []
    for s in sessions:
        stats = crud.get_session_stats(db, s.id)
        result.append(WorkoutSessionSummary(
            id=s.id,
            name=s.name,
            routine_name_snapshot=s.routine_name_snapshot,
            status=s.status,
            started_at=s.started_at,
            finished_at=s.finished_at,
            **stats,
        ))
    return result


@router.get("/dashboard", response_model=DashboardResponse)
def get_dashboard(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    active = crud.get_active_session(db, current_user.id)
    total = crud.get_session_count(db, current_user.id)
    recent_sessions = crud.get_completed_sessions(db, current_user.id, limit=5)
    recent = []
    for s in recent_sessions:
        stats = crud.get_session_stats(db, s.id)
        recent.append(WorkoutSessionSummary(
            id=s.id,
            name=s.name,
            routine_name_snapshot=s.routine_name_snapshot,
            status=s.status,
            started_at=s.started_at,
            finished_at=s.finished_at,
            **stats,
        ))
    weekly_rows = crud.get_weekly_activity(db, current_user.id, weeks=8)
    weekly = [
        WeeklyActivity(week_start=str(r.week_start), workout_count=r.count)
        for r in weekly_rows
    ]
    return DashboardResponse(
        total_workouts=total,
        active_session=active,
        recent_workouts=recent,
        weekly_activity=weekly,
    )


@router.get("/{session_id}", response_model=WorkoutSessionResponse)
def get_session(
    session_id: uuid.UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    session = crud.get_session_by_id(db, session_id, current_user.id)
    if not session:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Session not found")
    return session


@router.post("/{session_id}/finish", response_model=WorkoutSessionResponse)
def finish_workout(
    session_id: uuid.UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    session = crud.get_session_by_id(db, session_id, current_user.id)
    if not session:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Session not found")
    try:
        return crud.finish_workout(db, session)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.delete("/{session_id}/discard", status_code=status.HTTP_204_NO_CONTENT)
def discard_workout(
    session_id: uuid.UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    session = crud.get_session_by_id(db, session_id, current_user.id)
    if not session:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Session not found")
    try:
        crud.discard_workout(db, session)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.post("/{session_id}/exercises", response_model=WorkoutExerciseResponse, status_code=status.HTTP_201_CREATED)
def add_exercise(
    session_id: uuid.UUID,
    data: WorkoutExerciseCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    session = crud.get_session_by_id(db, session_id, current_user.id)
    if not session:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Session not found")
    if session.status != "active":
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Session is not active")
    try:
        return crud.add_workout_exercise(db, session_id, data)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail=str(e))


@router.delete("/{session_id}/exercises/{we_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove_exercise(
    session_id: uuid.UUID,
    we_id: uuid.UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    session = crud.get_session_by_id(db, session_id, current_user.id)
    if not session or session.status != "active":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Active session not found")
    we = crud.get_workout_exercise_by_id(db, we_id)
    if not we or we.session_id != session_id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Exercise not found in session")
    crud.delete_workout_exercise(db, we)


@router.post("/{session_id}/exercises/{we_id}/sets", response_model=ExerciseSetResponse, status_code=status.HTTP_201_CREATED)
def add_set(
    session_id: uuid.UUID,
    we_id: uuid.UUID,
    data: ExerciseSetCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    session = crud.get_session_by_id(db, session_id, current_user.id)
    if not session or session.status != "active":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Active session not found")
    we = crud.get_workout_exercise_by_id(db, we_id)
    if not we or we.session_id != session_id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Exercise not found in session")
    return crud.add_set(db, we_id, data)


@router.put("/{session_id}/exercises/{we_id}/sets/{set_id}", response_model=ExerciseSetResponse)
def update_set(
    session_id: uuid.UUID,
    we_id: uuid.UUID,
    set_id: uuid.UUID,
    data: ExerciseSetUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    session = crud.get_session_by_id(db, session_id, current_user.id)
    if not session or session.status != "active":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Active session not found")
    es = crud.get_set_by_id(db, set_id)
    if not es or es.workout_exercise_id != we_id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Set not found")
    return crud.update_set(db, es, data)


@router.delete("/{session_id}/exercises/{we_id}/sets/{set_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_set(
    session_id: uuid.UUID,
    we_id: uuid.UUID,
    set_id: uuid.UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    session = crud.get_session_by_id(db, session_id, current_user.id)
    if not session or session.status != "active":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Active session not found")
    es = crud.get_set_by_id(db, set_id)
    if not es or es.workout_exercise_id != we_id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Set not found")
    crud.delete_set(db, es)


@router.get("/progress/exercise/{exercise_id}", response_model=ExerciseProgressResponse)
def get_exercise_progress(
    exercise_id: uuid.UUID,
    limit: int = Query(10, ge=1, le=50),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    exercise = crud.get_exercise_by_id(db, exercise_id)
    if not exercise:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Exercise not found")
    rows = crud.get_exercise_history(db, current_user.id, exercise_id, limit=limit)
    history = [
        ExerciseSetHistory(
            session_id=r.id,
            session_date=r.finished_at,
            set_number=r.set_number,
            weight_kg=r.weight_kg,
            reps=r.reps,
            is_completed=r.is_completed,
        )
        for r in rows
    ]
    best_weight = max((r.weight_kg for r in rows if r.weight_kg), default=None)
    best_reps = max((r.reps for r in rows if r.reps), default=None)
    return ExerciseProgressResponse(
        exercise_id=exercise.id,
        exercise_name=exercise.name,
        history=history,
        best_weight_kg=best_weight,
        best_reps=best_reps,
    )
