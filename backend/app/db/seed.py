"""
Seed data for the exercise library.
Idempotent - will not create duplicates.
"""
from sqlalchemy.orm import Session
from sqlalchemy import select
from app.models.models import Exercise

SEED_EXERCISES = [
    # Chest
    {"name": "Barbell Bench Press", "muscle_group": "chest", "exercise_type": "barbell", "equipment": "barbell", "description": "Compound chest press with a barbell on a flat bench."},
    {"name": "Incline Dumbbell Press", "muscle_group": "chest", "exercise_type": "dumbbell", "equipment": "dumbbells", "description": "Chest press on incline bench with dumbbells."},
    {"name": "Cable Fly", "muscle_group": "chest", "exercise_type": "cable", "equipment": "cable machine", "description": "Isolation fly movement using cable machine."},
    {"name": "Push-Up", "muscle_group": "chest", "exercise_type": "bodyweight", "equipment": None, "description": "Classic bodyweight push-up."},
    # Back
    {"name": "Pull-Up", "muscle_group": "back", "exercise_type": "bodyweight", "equipment": "pull-up bar", "description": "Classic bodyweight pull-up."},
    {"name": "Barbell Row", "muscle_group": "back", "exercise_type": "barbell", "equipment": "barbell", "description": "Compound row movement with a barbell."},
    {"name": "Lat Pulldown", "muscle_group": "back", "exercise_type": "machine", "equipment": "cable machine", "description": "Lat pulldown on cable machine."},
    {"name": "Seated Cable Row", "muscle_group": "back", "exercise_type": "cable", "equipment": "cable machine", "description": "Seated row using cable machine."},
    {"name": "Dumbbell Row", "muscle_group": "back", "exercise_type": "dumbbell", "equipment": "dumbbells", "description": "Single-arm dumbbell row."},
    # Shoulders
    {"name": "Overhead Press", "muscle_group": "shoulders", "exercise_type": "barbell", "equipment": "barbell", "description": "Compound shoulder press with barbell."},
    {"name": "Dumbbell Lateral Raise", "muscle_group": "shoulders", "exercise_type": "dumbbell", "equipment": "dumbbells", "description": "Isolation lateral raise with dumbbells."},
    {"name": "Face Pull", "muscle_group": "shoulders", "exercise_type": "cable", "equipment": "cable machine", "description": "Rear delt and rotator cuff exercise."},
    # Biceps
    {"name": "Barbell Curl", "muscle_group": "biceps", "exercise_type": "barbell", "equipment": "barbell", "description": "Classic barbell bicep curl."},
    {"name": "Dumbbell Curl", "muscle_group": "biceps", "exercise_type": "dumbbell", "equipment": "dumbbells", "description": "Alternating dumbbell bicep curl."},
    {"name": "Hammer Curl", "muscle_group": "biceps", "exercise_type": "dumbbell", "equipment": "dumbbells", "description": "Neutral-grip dumbbell curl."},
    # Triceps
    {"name": "Tricep Pushdown", "muscle_group": "triceps", "exercise_type": "cable", "equipment": "cable machine", "description": "Cable tricep pushdown."},
    {"name": "Skull Crusher", "muscle_group": "triceps", "exercise_type": "barbell", "equipment": "barbell", "description": "Lying barbell tricep extension."},
    {"name": "Dips", "muscle_group": "triceps", "exercise_type": "bodyweight", "equipment": "dip bars", "description": "Bodyweight dips for triceps."},
    # Legs
    {"name": "Barbell Squat", "muscle_group": "quadriceps", "exercise_type": "barbell", "equipment": "barbell", "description": "Compound barbell squat."},
    {"name": "Leg Press", "muscle_group": "quadriceps", "exercise_type": "machine", "equipment": "leg press machine", "description": "Machine leg press."},
    {"name": "Romanian Deadlift", "muscle_group": "hamstrings", "exercise_type": "barbell", "equipment": "barbell", "description": "Hip hinge movement targeting hamstrings."},
    {"name": "Leg Curl", "muscle_group": "hamstrings", "exercise_type": "machine", "equipment": "leg curl machine", "description": "Lying or seated leg curl machine."},
    {"name": "Hip Thrust", "muscle_group": "glutes", "exercise_type": "barbell", "equipment": "barbell", "description": "Barbell hip thrust for glute development."},
    {"name": "Calf Raise", "muscle_group": "calves", "exercise_type": "machine", "equipment": "calf raise machine", "description": "Standing or seated calf raise."},
    # Core
    {"name": "Plank", "muscle_group": "core", "exercise_type": "bodyweight", "equipment": None, "description": "Core stabilization plank hold."},
    {"name": "Deadlift", "muscle_group": "back", "exercise_type": "barbell", "equipment": "barbell", "description": "Compound full-body deadlift."},
]


def seed_exercises(db: Session) -> None:
    for data in SEED_EXERCISES:
        existing = db.execute(
            select(Exercise).where(
                Exercise.name == data["name"],
                Exercise.is_custom == False,
            )
        ).scalar_one_or_none()
        if not existing:
            exercise = Exercise(
                name=data["name"],
                muscle_group=data["muscle_group"],
                exercise_type=data["exercise_type"],
                equipment=data.get("equipment"),
                description=data.get("description"),
                is_custom=False,
            )
            db.add(exercise)
    db.commit()
