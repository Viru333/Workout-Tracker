import uuid
from datetime import datetime
from typing import Optional, List
from pydantic import BaseModel, EmailStr, field_validator


# ─── Token ───────────────────────────────────────────────────────────────────

class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"


class TokenData(BaseModel):
    user_id: Optional[str] = None


# ─── User ────────────────────────────────────────────────────────────────────

class UserBase(BaseModel):
    email: str
    name: str
    weight_unit: str = "kg"


class UserCreate(UserBase):
    password: str

    @field_validator("password")
    @classmethod
    def password_min_length(cls, v: str) -> str:
        if len(v) < 8:
            raise ValueError("Password must be at least 8 characters")
        return v


class UserUpdate(BaseModel):
    name: Optional[str] = None
    weight_unit: Optional[str] = None


class UserResponse(UserBase):
    id: uuid.UUID
    is_active: bool
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


# ─── Exercise ─────────────────────────────────────────────────────────────────

class ExerciseBase(BaseModel):
    name: str
    muscle_group: str
    equipment: Optional[str] = None
    exercise_type: str
    description: Optional[str] = None


class ExerciseCreate(ExerciseBase):
    pass


class ExerciseUpdate(BaseModel):
    name: Optional[str] = None
    muscle_group: Optional[str] = None
    equipment: Optional[str] = None
    exercise_type: Optional[str] = None
    description: Optional[str] = None


class ExerciseResponse(ExerciseBase):
    id: uuid.UUID
    is_custom: bool
    created_by_id: Optional[uuid.UUID] = None
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


# ─── Routine ──────────────────────────────────────────────────────────────────

class RoutineExerciseBase(BaseModel):
    exercise_id: uuid.UUID
    order_index: int = 0
    planned_sets: int = 3
    target_reps: Optional[int] = None
    notes: Optional[str] = None


class RoutineExerciseCreate(RoutineExerciseBase):
    pass


class RoutineExerciseUpdate(BaseModel):
    order_index: Optional[int] = None
    planned_sets: Optional[int] = None
    target_reps: Optional[int] = None
    notes: Optional[str] = None


class RoutineExerciseResponse(RoutineExerciseBase):
    id: uuid.UUID
    routine_id: uuid.UUID
    exercise: ExerciseResponse

    model_config = {"from_attributes": True}


class RoutineBase(BaseModel):
    name: str
    description: Optional[str] = None


class RoutineCreate(RoutineBase):
    exercises: Optional[List[RoutineExerciseCreate]] = None


class RoutineUpdate(BaseModel):
    name: Optional[str] = None
    description: Optional[str] = None


class RoutineResponse(RoutineBase):
    id: uuid.UUID
    user_id: uuid.UUID
    created_at: datetime
    updated_at: datetime
    routine_exercises: List[RoutineExerciseResponse] = []

    model_config = {"from_attributes": True}


# ─── Workout Sets ─────────────────────────────────────────────────────────────

class ExerciseSetBase(BaseModel):
    set_number: int
    weight_kg: Optional[float] = None
    reps: Optional[int] = None
    is_completed: bool = False
    notes: Optional[str] = None


class ExerciseSetCreate(ExerciseSetBase):
    pass


class ExerciseSetUpdate(BaseModel):
    weight_kg: Optional[float] = None
    reps: Optional[int] = None
    is_completed: Optional[bool] = None
    notes: Optional[str] = None


class ExerciseSetResponse(ExerciseSetBase):
    id: uuid.UUID
    workout_exercise_id: uuid.UUID
    completed_at: Optional[datetime] = None

    model_config = {"from_attributes": True}


# ─── Workout Exercises ────────────────────────────────────────────────────────

class WorkoutExerciseCreate(BaseModel):
    exercise_id: uuid.UUID
    order_index: int = 0
    notes: Optional[str] = None


class WorkoutExerciseResponse(BaseModel):
    id: uuid.UUID
    session_id: uuid.UUID
    exercise_id: uuid.UUID
    exercise_name_snapshot: str
    order_index: int
    notes: Optional[str] = None
    sets: List[ExerciseSetResponse] = []
    exercise: ExerciseResponse

    model_config = {"from_attributes": True}


# ─── Workout Session ─────────────────────────────────────────────────────────

class WorkoutSessionStart(BaseModel):
    source_routine_id: Optional[uuid.UUID] = None
    name: Optional[str] = None


class WorkoutSessionResponse(BaseModel):
    id: uuid.UUID
    user_id: uuid.UUID
    source_routine_id: Optional[uuid.UUID] = None
    routine_name_snapshot: Optional[str] = None
    name: Optional[str] = None
    status: str
    started_at: datetime
    finished_at: Optional[datetime] = None
    notes: Optional[str] = None
    workout_exercises: List[WorkoutExerciseResponse] = []

    model_config = {"from_attributes": True}


class WorkoutSessionSummary(BaseModel):
    id: uuid.UUID
    name: Optional[str] = None
    routine_name_snapshot: Optional[str] = None
    status: str
    started_at: datetime
    finished_at: Optional[datetime] = None
    total_exercises: int = 0
    total_sets: int = 0
    total_volume_kg: float = 0.0

    model_config = {"from_attributes": True}


# ─── Progress ─────────────────────────────────────────────────────────────────

class ExerciseSetHistory(BaseModel):
    session_id: uuid.UUID
    session_date: datetime
    set_number: int
    weight_kg: Optional[float] = None
    reps: Optional[int] = None
    is_completed: bool


class ExerciseProgressResponse(BaseModel):
    exercise_id: uuid.UUID
    exercise_name: str
    history: List[ExerciseSetHistory]
    best_weight_kg: Optional[float] = None
    best_reps: Optional[int] = None


class WeeklyActivity(BaseModel):
    week_start: str
    workout_count: int


class DashboardResponse(BaseModel):
    total_workouts: int
    active_session: Optional[WorkoutSessionResponse] = None
    recent_workouts: List[WorkoutSessionSummary] = []
    weekly_activity: List[WeeklyActivity] = []


# ─── Login ─────────────────────────────────────────────────────────────────────

class LoginRequest(BaseModel):
    email: str
    password: str
