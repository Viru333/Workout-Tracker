import 'package:flutter_test/flutter_test.dart';
import 'package:gym_tracker/core/models/models.dart';

void main() {
  group('Model Serialization Tests', () {
    test('User.fromJson creates valid User', () {
      final json = {
        'id': '123e4567-e89b-12d3-a456-426614174000',
        'email': 'admin@gymtracker.local',
        'name': 'Admin User',
        'weight_unit': 'kg',
        'is_active': true,
      };
      final user = User.fromJson(json);
      expect(user.id, '123e4567-e89b-12d3-a456-426614174000');
      expect(user.email, 'admin@gymtracker.local');
      expect(user.name, 'Admin User');
      expect(user.weightUnit, 'kg');
      expect(user.isActive, true);
    });

    test('Exercise.fromJson and toJson work correctly', () {
      final json = {
        'id': '123e4567-e89b-12d3-a456-426614174001',
        'name': 'Barbell Bench Press',
        'muscle_group': 'chest',
        'equipment': 'barbell',
        'exercise_type': 'barbell',
        'is_custom': false,
        'description': 'Flat bench press',
      };
      final exercise = Exercise.fromJson(json);
      expect(exercise.name, 'Barbell Bench Press');
      expect(exercise.muscleGroup, 'chest');
      expect(exercise.isCustom, false);

      final out = exercise.toJson();
      expect(out['name'], 'Barbell Bench Press');
      expect(out['exercise_type'], 'barbell');
    });

    test('ExerciseSet copyWith works correctly', () {
      final set = ExerciseSet(
        id: 's1',
        workoutExerciseId: 'we1',
        setNumber: 1,
        weightKg: 80.0,
        reps: 10,
        isCompleted: false,
      );
      final updated = set.copyWith(weightKg: 85.0, isCompleted: true);
      expect(updated.weightKg, 85.0);
      expect(updated.reps, 10);
      expect(updated.isCompleted, true);
      expect(updated.id, 's1');
    });

    test('WorkoutSession duration calculates properly', () {
      final start = DateTime(2026, 11, 24, 10, 0, 0);
      final end = DateTime(2026, 11, 24, 11, 15, 0);
      final session = WorkoutSession(
        id: 'ws1',
        name: 'Morning Workout',
        status: 'completed',
        startedAt: start,
        finishedAt: end,
        workoutExercises: [],
      );
      expect(session.duration.inMinutes, 75);
      expect(session.displayName, 'Morning Workout');
    });
  });
}
