"""Initial schema

Revision ID: 001_initial_schema
Revises: 
Create Date: 2026-11-24 00:00:00.000000

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = '001_initial_schema'
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    # Users
    op.create_table(
        'users',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('email', sa.String(255), nullable=False),
        sa.Column('name', sa.String(255), nullable=False),
        sa.Column('hashed_password', sa.String(255), nullable=False),
        sa.Column('is_active', sa.Boolean(), nullable=False, server_default='true'),
        sa.Column('weight_unit', sa.String(10), nullable=False, server_default='kg'),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
    )
    op.create_index('ix_users_email', 'users', ['email'], unique=True)

    # Exercises
    op.create_table(
        'exercises',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('name', sa.String(255), nullable=False),
        sa.Column('muscle_group', sa.String(50), nullable=False),
        sa.Column('equipment', sa.String(100), nullable=True),
        sa.Column('exercise_type', sa.String(50), nullable=False),
        sa.Column('is_custom', sa.Boolean(), nullable=False, server_default='false'),
        sa.Column('created_by_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='SET NULL'), nullable=True),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
        sa.UniqueConstraint('name', 'created_by_id', name='uq_exercise_name_creator'),
    )
    op.create_index('ix_exercises_name', 'exercises', ['name'])

    # Routines
    op.create_table(
        'routines',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('user_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('name', sa.String(255), nullable=False),
        sa.Column('description', sa.Text(), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
        sa.Column('updated_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
    )

    # Routine Exercises
    op.create_table(
        'routine_exercises',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('routine_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('routines.id', ondelete='CASCADE'), nullable=False),
        sa.Column('exercise_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('exercises.id', ondelete='RESTRICT'), nullable=False),
        sa.Column('order_index', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('planned_sets', sa.Integer(), nullable=False, server_default='3'),
        sa.Column('target_reps', sa.Integer(), nullable=True),
        sa.Column('notes', sa.Text(), nullable=True),
        sa.UniqueConstraint('routine_id', 'order_index', name='uq_routine_exercise_order'),
        sa.CheckConstraint('planned_sets > 0', name='ck_planned_sets_positive'),
    )

    # Workout Sessions
    op.create_table(
        'workout_sessions',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('user_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('users.id', ondelete='CASCADE'), nullable=False),
        sa.Column('source_routine_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('routines.id', ondelete='SET NULL'), nullable=True),
        sa.Column('routine_name_snapshot', sa.String(255), nullable=True),
        sa.Column('name', sa.String(255), nullable=True),
        sa.Column('status', sa.String(20), nullable=False, server_default='active'),
        sa.Column('started_at', sa.DateTime(timezone=True), nullable=False, server_default=sa.text('now()')),
        sa.Column('finished_at', sa.DateTime(timezone=True), nullable=True),
        sa.Column('notes', sa.Text(), nullable=True),
        sa.CheckConstraint("status IN ('active', 'completed')", name='ck_session_status'),
    )
    # Partial unique index: one active session per user
    op.execute(
        "CREATE UNIQUE INDEX uq_one_active_session_per_user ON workout_sessions (user_id) WHERE status = 'active'"
    )

    # Workout Exercises
    op.create_table(
        'workout_exercises',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('session_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('workout_sessions.id', ondelete='CASCADE'), nullable=False),
        sa.Column('exercise_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('exercises.id', ondelete='RESTRICT'), nullable=False),
        sa.Column('exercise_name_snapshot', sa.String(255), nullable=False),
        sa.Column('order_index', sa.Integer(), nullable=False, server_default='0'),
        sa.Column('notes', sa.Text(), nullable=True),
    )

    # Exercise Sets
    op.create_table(
        'exercise_sets',
        sa.Column('id', postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column('workout_exercise_id', postgresql.UUID(as_uuid=True), sa.ForeignKey('workout_exercises.id', ondelete='CASCADE'), nullable=False),
        sa.Column('set_number', sa.Integer(), nullable=False),
        sa.Column('weight_kg', sa.Float(), nullable=True),
        sa.Column('reps', sa.Integer(), nullable=True),
        sa.Column('is_completed', sa.Boolean(), nullable=False, server_default='false'),
        sa.Column('notes', sa.Text(), nullable=True),
        sa.Column('completed_at', sa.DateTime(timezone=True), nullable=True),
        sa.UniqueConstraint('workout_exercise_id', 'set_number', name='uq_set_number_per_exercise'),
        sa.CheckConstraint('set_number > 0', name='ck_set_number_positive'),
        sa.CheckConstraint('weight_kg >= 0 OR weight_kg IS NULL', name='ck_weight_non_negative'),
        sa.CheckConstraint('reps >= 0 OR reps IS NULL', name='ck_reps_non_negative'),
    )


def downgrade() -> None:
    op.drop_table('exercise_sets')
    op.drop_table('workout_exercises')
    op.drop_index('uq_one_active_session_per_user')
    op.drop_table('workout_sessions')
    op.drop_table('routine_exercises')
    op.drop_table('routines')
    op.drop_index('ix_exercises_name', 'exercises')
    op.drop_table('exercises')
    op.drop_index('ix_users_email', 'users')
    op.drop_table('users')
