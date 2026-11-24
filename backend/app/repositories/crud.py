from sqlalchemy.orm import Session
from sqlalchemy import select, func, and_, desc
from typing import Optional, List
import uuid
from datetime import datetime, timezone

from app.models.models import (
    User, Exercise, Routine, RoutineExercise,
    WorkoutSession, WorkoutExercise, ExerciseSet
)
from app.schemas.schemas import (
    ExerciseCreate, ExerciseUpdate,
    RoutineCreate, RoutineUpdate, RoutineExerciseCreate, RoutineExerciseUpdate,
    WorkoutExerciseCreate, ExerciseSetCreate, ExerciseSetUpdate,
    WorkoutSessionStart
)
from app.core.security import get_password_hash


# ─── Users ────────────────────────────────────────────────────────────────────

def get_user_by_email(db: Session, email: str) -> Optional[User]:
    return db.execute(select(User).where(User.email == email)).scalar_one_or_none()


def get_user_by_id(db: Session, user_id: uuid.UUID) -> Optional[User]:
    return db.get(User, user_id)


def create_user(db: Session, email: str, name: str, password: str) -> User:
    user = User(
        email=email,
        name=name,
        hashed_password=get_password_hash(password),
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return user


# ─── Exercises ────────────────────────────────────────────────────────────────

def get_exercises(
    db: Session,
    search: Optional[str] = None,
    muscle_group: Optional[str] = None,
    exercise_type: Optional[str] = None,
    skip: int = 0,
    limit: int = 100,
) -> List[Exercise]:
    query = select(Exercise)
    if search:
        query = query.where(Exercise.name.ilike(f"%{search}%"))
    if muscle_group:
        query = query.where(Exercise.muscle_group == muscle_group)
    if exercise_type:
        query = query.where(Exercise.exercise_type == exercise_type)
    query = query.offset(skip).limit(limit).order_by(Exercise.name)
    return list(db.execute(query).scalars().all())


def get_exercise_by_id(db: Session, exercise_id: uuid.UUID) -> Optional[Exercise]:
    return db.get(Exercise, exercise_id)


def create_exercise(db: Session, data: ExerciseCreate, user_id: Optional[uuid.UUID] = None, is_custom: bool = True) -> Exercise:
    exercise = Exercise(
        name=data.name,
        muscle_group=data.muscle_group,
        equipment=data.equipment,
        exercise_type=data.exercise_type,
        description=data.description,
        is_custom=is_custom,
        created_by_id=user_id,
    )
    db.add(exercise)
    db.commit()
    db.refresh(exercise)
    return exercise


def update_exercise(db: Session, exercise: Exercise, data: ExerciseUpdate) -> Exercise:
    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(exercise, field, value)
    exercise.updated_at = datetime.now(timezone.utc)
    db.commit()
    db.refresh(exercise)
    return exercise


def delete_exercise(db: Session, exercise: Exercise) -> None:
    db.delete(exercise)
    db.commit()


# ─── Routines ─────────────────────────────────────────────────────────────────

def get_routines(db: Session, user_id: uuid.UUID) -> List[Routine]:
    return list(db.execute(
        select(Routine).where(Routine.user_id == user_id).order_by(Routine.created_at.desc())
    ).scalars().all())


def get_routine_by_id(db: Session, routine_id: uuid.UUID, user_id: uuid.UUID) -> Optional[Routine]:
    return db.execute(
        select(Routine).where(Routine.id == routine_id, Routine.user_id == user_id)
    ).scalar_one_or_none()


def create_routine(db: Session, data: RoutineCreate, user_id: uuid.UUID) -> Routine:
    routine = Routine(
        user_id=user_id,
        name=data.name,
        description=data.description,
    )
    db.add(routine)
    db.flush()
    if data.exercises:
        for i, ex_data in enumerate(data.exercises):
            re = RoutineExercise(
                routine_id=routine.id,
                exercise_id=ex_data.exercise_id,
                order_index=ex_data.order_index if ex_data.order_index is not None else i,
                planned_sets=ex_data.planned_sets,
                target_reps=ex_data.target_reps,
                notes=ex_data.notes,
            )
            db.add(re)
    db.commit()
    db.refresh(routine)
    return routine


def update_routine(db: Session, routine: Routine, data: RoutineUpdate) -> Routine:
    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(routine, field, value)
    routine.updated_at = datetime.now(timezone.utc)
    db.commit()
    db.refresh(routine)
    return routine


def delete_routine(db: Session, routine: Routine) -> None:
    db.delete(routine)
    db.commit()


def add_routine_exercise(db: Session, routine_id: uuid.UUID, data: RoutineExerciseCreate) -> RoutineExercise:
    # Get max order index
    result = db.execute(
        select(func.max(RoutineExercise.order_index)).where(RoutineExercise.routine_id == routine_id)
    ).scalar()
    max_idx = result if result is not None else -1

    re = RoutineExercise(
        routine_id=routine_id,
        exercise_id=data.exercise_id,
        order_index=data.order_index if data.order_index is not None else max_idx + 1,
        planned_sets=data.planned_sets,
        target_reps=data.target_reps,
        notes=data.notes,
    )
    db.add(re)
    db.commit()
    db.refresh(re)
    return re


def update_routine_exercise(db: Session, re: RoutineExercise, data: RoutineExerciseUpdate) -> RoutineExercise:
    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(re, field, value)
    db.commit()
    db.refresh(re)
    return re


def delete_routine_exercise(db: Session, re: RoutineExercise) -> None:
    db.delete(re)
    db.commit()


def get_routine_exercise_by_id(db: Session, re_id: uuid.UUID) -> Optional[RoutineExercise]:
    return db.get(RoutineExercise, re_id)


# ─── Workout Sessions ─────────────────────────────────────────────────────────

def get_active_session(db: Session, user_id: uuid.UUID) -> Optional[WorkoutSession]:
    return db.execute(
        select(WorkoutSession).where(
            WorkoutSession.user_id == user_id,
            WorkoutSession.status == "active"
        )
    ).scalar_one_or_none()


def get_session_by_id(db: Session, session_id: uuid.UUID, user_id: uuid.UUID) -> Optional[WorkoutSession]:
    return db.execute(
        select(WorkoutSession).where(
            WorkoutSession.id == session_id,
            WorkoutSession.user_id == user_id
        )
    ).scalar_one_or_none()


def start_workout(db: Session, user_id: uuid.UUID, data: WorkoutSessionStart) -> WorkoutSession:
    # Check no active session
    existing = get_active_session(db, user_id)
    if existing:
        raise ValueError("An active workout session already exists")

    name = data.name
    routine_name_snapshot = None

    if data.source_routine_id:
        routine = db.get(Routine, data.source_routine_id)
        if routine and routine.user_id == user_id:
            routine_name_snapshot = routine.name
            if not name:
                name = routine.name

    session = WorkoutSession(
        user_id=user_id,
        source_routine_id=data.source_routine_id,
        routine_name_snapshot=routine_name_snapshot,
        name=name,
        status="active",
    )
    db.add(session)
    db.flush()

    # Pre-populate exercises from routine
    if data.source_routine_id:
        routine = db.get(Routine, data.source_routine_id)
        if routine and routine.user_id == user_id:
            for re in routine.routine_exercises:
                we = WorkoutExercise(
                    session_id=session.id,
                    exercise_id=re.exercise_id,
                    exercise_name_snapshot=re.exercise.name,
                    order_index=re.order_index,
                )
                db.add(we)

    db.commit()
    db.refresh(session)
    return session


def finish_workout(db: Session, session: WorkoutSession) -> WorkoutSession:
    if session.status != "active":
        raise ValueError("Session is not active")
    session.status = "completed"
    session.finished_at = datetime.now(timezone.utc)
    db.commit()
    db.refresh(session)
    return session


def discard_workout(db: Session, session: WorkoutSession) -> None:
    if session.status != "active":
        raise ValueError("Session is not active")
    db.delete(session)
    db.commit()


def get_completed_sessions(
    db: Session, user_id: uuid.UUID, skip: int = 0, limit: int = 20
) -> List[WorkoutSession]:
    return list(db.execute(
        select(WorkoutSession)
        .where(WorkoutSession.user_id == user_id, WorkoutSession.status == "completed")
        .order_by(WorkoutSession.finished_at.desc())
        .offset(skip).limit(limit)
    ).scalars().all())


def get_session_count(db: Session, user_id: uuid.UUID) -> int:
    return db.execute(
        select(func.count(WorkoutSession.id)).where(
            WorkoutSession.user_id == user_id,
            WorkoutSession.status == "completed"
        )
    ).scalar_one()


# ─── Workout Exercises ─────────────────────────────────────────────────────────

def add_workout_exercise(db: Session, session_id: uuid.UUID, data: WorkoutExerciseCreate) -> WorkoutExercise:
    exercise = db.get(Exercise, data.exercise_id)
    if not exercise:
        raise ValueError("Exercise not found")

    result = db.execute(
        select(func.max(WorkoutExercise.order_index)).where(WorkoutExercise.session_id == session_id)
    ).scalar()
    max_idx = result if result is not None else -1

    we = WorkoutExercise(
        session_id=session_id,
        exercise_id=data.exercise_id,
        exercise_name_snapshot=exercise.name,
        order_index=data.order_index if data.order_index is not None else max_idx + 1,
        notes=data.notes,
    )
    db.add(we)
    db.commit()
    db.refresh(we)
    return we


def get_workout_exercise_by_id(db: Session, we_id: uuid.UUID) -> Optional[WorkoutExercise]:
    return db.get(WorkoutExercise, we_id)


def delete_workout_exercise(db: Session, we: WorkoutExercise) -> None:
    db.delete(we)
    db.commit()


# ─── Exercise Sets ─────────────────────────────────────────────────────────────

def add_set(db: Session, workout_exercise_id: uuid.UUID, data: ExerciseSetCreate) -> ExerciseSet:
    es = ExerciseSet(
        workout_exercise_id=workout_exercise_id,
        set_number=data.set_number,
        weight_kg=data.weight_kg,
        reps=data.reps,
        is_completed=data.is_completed,
        notes=data.notes,
        completed_at=datetime.now(timezone.utc) if data.is_completed else None,
    )
    db.add(es)
    db.commit()
    db.refresh(es)
    return es


def get_set_by_id(db: Session, set_id: uuid.UUID) -> Optional[ExerciseSet]:
    return db.get(ExerciseSet, set_id)


def update_set(db: Session, es: ExerciseSet, data: ExerciseSetUpdate) -> ExerciseSet:
    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(es, field, value)
    if data.is_completed is True and es.completed_at is None:
        es.completed_at = datetime.now(timezone.utc)
    elif data.is_completed is False:
        es.completed_at = None
    db.commit()
    db.refresh(es)
    return es


def delete_set(db: Session, es: ExerciseSet) -> None:
    db.delete(es)
    db.commit()


# ─── Progress ─────────────────────────────────────────────────────────────────

def get_exercise_history(
    db: Session, user_id: uuid.UUID, exercise_id: uuid.UUID, limit: int = 10
) -> list:
    rows = db.execute(
        select(
            WorkoutSession.id,
            WorkoutSession.finished_at,
            ExerciseSet.set_number,
            ExerciseSet.weight_kg,
            ExerciseSet.reps,
            ExerciseSet.is_completed,
        )
        .join(WorkoutExercise, WorkoutSession.id == WorkoutExercise.session_id)
        .join(ExerciseSet, WorkoutExercise.id == ExerciseSet.workout_exercise_id)
        .where(
            WorkoutSession.user_id == user_id,
            WorkoutSession.status == "completed",
            WorkoutExercise.exercise_id == exercise_id,
            ExerciseSet.is_completed == True,
        )
        .order_by(WorkoutSession.finished_at.desc())
        .limit(limit * 10)
    ).all()
    return rows


def get_weekly_activity(db: Session, user_id: uuid.UUID, weeks: int = 8) -> list:
    rows = db.execute(
        select(
            func.date_trunc('week', WorkoutSession.finished_at).label('week_start'),
            func.count(WorkoutSession.id).label('count')
        )
        .where(
            WorkoutSession.user_id == user_id,
            WorkoutSession.status == "completed",
        )
        .group_by(func.date_trunc('week', WorkoutSession.finished_at))
        .order_by(desc('week_start'))
        .limit(weeks)
    ).all()
    return rows


def get_session_stats(db: Session, session_id: uuid.UUID) -> dict:
    total_exercises = db.execute(
        select(func.count(WorkoutExercise.id)).where(WorkoutExercise.session_id == session_id)
    ).scalar() or 0

    set_stats = db.execute(
        select(
            func.count(ExerciseSet.id).label('total_sets'),
            func.coalesce(func.sum(ExerciseSet.weight_kg * ExerciseSet.reps), 0).label('total_volume_kg'),
        )
        .join(WorkoutExercise, ExerciseSet.workout_exercise_id == WorkoutExercise.id)
        .where(
            WorkoutExercise.session_id == session_id,
            ExerciseSet.is_completed == True,
        )
    ).one()

    return {
        "total_exercises": total_exercises,
        "total_sets": set_stats.total_sets or 0,
        "total_volume_kg": float(set_stats.total_volume_kg or 0),
    }
