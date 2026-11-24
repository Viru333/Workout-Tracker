from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
import uuid

from app.db.database import get_db
from app.api.deps import get_current_user
from app.repositories import crud
from app.schemas.schemas import (
    RoutineCreate, RoutineUpdate, RoutineResponse,
    RoutineExerciseCreate, RoutineExerciseUpdate, RoutineExerciseResponse
)
from app.models.models import User

router = APIRouter(prefix="/routines", tags=["Routines"])


@router.get("", response_model=List[RoutineResponse])
def list_routines(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return crud.get_routines(db, current_user.id)


@router.post("", response_model=RoutineResponse, status_code=status.HTTP_201_CREATED)
def create_routine(
    data: RoutineCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    return crud.create_routine(db, data, current_user.id)


@router.get("/{routine_id}", response_model=RoutineResponse)
def get_routine(
    routine_id: uuid.UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    routine = crud.get_routine_by_id(db, routine_id, current_user.id)
    if not routine:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Routine not found")
    return routine


@router.put("/{routine_id}", response_model=RoutineResponse)
def update_routine(
    routine_id: uuid.UUID,
    data: RoutineUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    routine = crud.get_routine_by_id(db, routine_id, current_user.id)
    if not routine:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Routine not found")
    return crud.update_routine(db, routine, data)


@router.delete("/{routine_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_routine(
    routine_id: uuid.UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    routine = crud.get_routine_by_id(db, routine_id, current_user.id)
    if not routine:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Routine not found")
    crud.delete_routine(db, routine)


@router.post("/{routine_id}/exercises", response_model=RoutineExerciseResponse, status_code=status.HTTP_201_CREATED)
def add_exercise_to_routine(
    routine_id: uuid.UUID,
    data: RoutineExerciseCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    routine = crud.get_routine_by_id(db, routine_id, current_user.id)
    if not routine:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Routine not found")
    exercise = crud.get_exercise_by_id(db, data.exercise_id)
    if not exercise:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Exercise not found")
    return crud.add_routine_exercise(db, routine_id, data)


@router.put("/{routine_id}/exercises/{re_id}", response_model=RoutineExerciseResponse)
def update_routine_exercise(
    routine_id: uuid.UUID,
    re_id: uuid.UUID,
    data: RoutineExerciseUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    routine = crud.get_routine_by_id(db, routine_id, current_user.id)
    if not routine:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Routine not found")
    re = crud.get_routine_exercise_by_id(db, re_id)
    if not re or re.routine_id != routine_id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Routine exercise not found")
    return crud.update_routine_exercise(db, re, data)


@router.delete("/{routine_id}/exercises/{re_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove_exercise_from_routine(
    routine_id: uuid.UUID,
    re_id: uuid.UUID,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user),
):
    routine = crud.get_routine_by_id(db, routine_id, current_user.id)
    if not routine:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Routine not found")
    re = crud.get_routine_exercise_by_id(db, re_id)
    if not re or re.routine_id != routine_id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Routine exercise not found")
    crud.delete_routine_exercise(db, re)
