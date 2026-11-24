// API models mirroring backend schemas

class User {
  final String id;
  final String email;
  final String name;
  final String weightUnit;
  final bool isActive;

  User({
    required this.id,
    required this.email,
    required this.name,
    required this.weightUnit,
    required this.isActive,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'],
        email: json['email'],
        name: json['name'],
        weightUnit: json['weight_unit'] ?? 'kg',
        isActive: json['is_active'] ?? true,
      );
}

class Exercise {
  final String id;
  final String name;
  final String muscleGroup;
  final String? equipment;
  final String exerciseType;
  final bool isCustom;
  final String? description;

  Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    this.equipment,
    required this.exerciseType,
    required this.isCustom,
    this.description,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: json['id'],
        name: json['name'],
        muscleGroup: json['muscle_group'],
        equipment: json['equipment'],
        exerciseType: json['exercise_type'],
        isCustom: json['is_custom'] ?? false,
        description: json['description'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'muscle_group': muscleGroup,
        'equipment': equipment,
        'exercise_type': exerciseType,
        'is_custom': isCustom,
        'description': description,
      };
}

class RoutineExercise {
  final String id;
  final String routineId;
  final String exerciseId;
  final int orderIndex;
  final int plannedSets;
  final int? targetReps;
  final String? notes;
  final Exercise exercise;

  RoutineExercise({
    required this.id,
    required this.routineId,
    required this.exerciseId,
    required this.orderIndex,
    required this.plannedSets,
    this.targetReps,
    this.notes,
    required this.exercise,
  });

  factory RoutineExercise.fromJson(Map<String, dynamic> json) => RoutineExercise(
        id: json['id'],
        routineId: json['routine_id'],
        exerciseId: json['exercise_id'],
        orderIndex: json['order_index'] ?? 0,
        plannedSets: json['planned_sets'] ?? 3,
        targetReps: json['target_reps'],
        notes: json['notes'],
        exercise: Exercise.fromJson(json['exercise']),
      );
}

class Routine {
  final String id;
  final String name;
  final String? description;
  final List<RoutineExercise> routineExercises;

  Routine({
    required this.id,
    required this.name,
    this.description,
    required this.routineExercises,
  });

  factory Routine.fromJson(Map<String, dynamic> json) => Routine(
        id: json['id'],
        name: json['name'],
        description: json['description'],
        routineExercises: (json['routine_exercises'] as List<dynamic>? ?? [])
            .map((e) => RoutineExercise.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class ExerciseSet {
  final String id;
  final String workoutExerciseId;
  final int setNumber;
  final double? weightKg;
  final int? reps;
  final bool isCompleted;
  final String? notes;
  final DateTime? completedAt;

  ExerciseSet({
    required this.id,
    required this.workoutExerciseId,
    required this.setNumber,
    this.weightKg,
    this.reps,
    required this.isCompleted,
    this.notes,
    this.completedAt,
  });

  factory ExerciseSet.fromJson(Map<String, dynamic> json) => ExerciseSet(
        id: json['id'],
        workoutExerciseId: json['workout_exercise_id'],
        setNumber: json['set_number'],
        weightKg: (json['weight_kg'] as num?)?.toDouble(),
        reps: json['reps'],
        isCompleted: json['is_completed'] ?? false,
        notes: json['notes'],
        completedAt: json['completed_at'] != null
            ? DateTime.parse(json['completed_at']).toLocal()
            : null,
      );

  ExerciseSet copyWith({
    double? weightKg,
    int? reps,
    bool? isCompleted,
  }) =>
      ExerciseSet(
        id: id,
        workoutExerciseId: workoutExerciseId,
        setNumber: setNumber,
        weightKg: weightKg ?? this.weightKg,
        reps: reps ?? this.reps,
        isCompleted: isCompleted ?? this.isCompleted,
        notes: notes,
        completedAt: completedAt,
      );
}

class WorkoutExercise {
  final String id;
  final String sessionId;
  final String exerciseId;
  final String exerciseNameSnapshot;
  final int orderIndex;
  final String? notes;
  final List<ExerciseSet> sets;
  final Exercise exercise;

  WorkoutExercise({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.exerciseNameSnapshot,
    required this.orderIndex,
    this.notes,
    required this.sets,
    required this.exercise,
  });

  factory WorkoutExercise.fromJson(Map<String, dynamic> json) => WorkoutExercise(
        id: json['id'],
        sessionId: json['session_id'],
        exerciseId: json['exercise_id'],
        exerciseNameSnapshot: json['exercise_name_snapshot'],
        orderIndex: json['order_index'] ?? 0,
        notes: json['notes'],
        sets: (json['sets'] as List<dynamic>? ?? [])
            .map((s) => ExerciseSet.fromJson(s as Map<String, dynamic>))
            .toList(),
        exercise: Exercise.fromJson(json['exercise']),
      );
}

class WorkoutSession {
  final String id;
  final String? name;
  final String? routineNameSnapshot;
  final String? sourceRoutineId;
  final String status;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final String? notes;
  final List<WorkoutExercise> workoutExercises;

  WorkoutSession({
    required this.id,
    this.name,
    this.routineNameSnapshot,
    this.sourceRoutineId,
    required this.status,
    required this.startedAt,
    this.finishedAt,
    this.notes,
    required this.workoutExercises,
  });

  String get displayName =>
      name ?? routineNameSnapshot ?? 'Workout ${startedAt.day}/${startedAt.month}';

  Duration get duration {
    final end = finishedAt ?? DateTime.now();
    return end.difference(startedAt);
  }

  factory WorkoutSession.fromJson(Map<String, dynamic> json) => WorkoutSession(
        id: json['id'],
        name: json['name'],
        routineNameSnapshot: json['routine_name_snapshot'],
        sourceRoutineId: json['source_routine_id'],
        status: json['status'],
        startedAt: DateTime.parse(json['started_at']).toLocal(),
        finishedAt: json['finished_at'] != null
            ? DateTime.parse(json['finished_at']).toLocal()
            : null,
        notes: json['notes'],
        workoutExercises: (json['workout_exercises'] as List<dynamic>? ?? [])
            .map((e) => WorkoutExercise.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class WorkoutSessionSummary {
  final String id;
  final String? name;
  final String? routineNameSnapshot;
  final String status;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final int totalExercises;
  final int totalSets;
  final double totalVolumeKg;

  WorkoutSessionSummary({
    required this.id,
    this.name,
    this.routineNameSnapshot,
    required this.status,
    required this.startedAt,
    this.finishedAt,
    required this.totalExercises,
    required this.totalSets,
    required this.totalVolumeKg,
  });

  String get displayName =>
      name ?? routineNameSnapshot ?? 'Workout ${startedAt.day}/${startedAt.month}';

  Duration get duration {
    if (finishedAt == null) return Duration.zero;
    return finishedAt!.difference(startedAt);
  }

  factory WorkoutSessionSummary.fromJson(Map<String, dynamic> json) =>
      WorkoutSessionSummary(
        id: json['id'],
        name: json['name'],
        routineNameSnapshot: json['routine_name_snapshot'],
        status: json['status'],
        startedAt: DateTime.parse(json['started_at']).toLocal(),
        finishedAt: json['finished_at'] != null
            ? DateTime.parse(json['finished_at']).toLocal()
            : null,
        totalExercises: json['total_exercises'] ?? 0,
        totalSets: json['total_sets'] ?? 0,
        totalVolumeKg: (json['total_volume_kg'] as num?)?.toDouble() ?? 0.0,
      );
}

class DashboardData {
  final int totalWorkouts;
  final WorkoutSession? activeSession;
  final List<WorkoutSessionSummary> recentWorkouts;
  final List<WeeklyActivity> weeklyActivity;

  DashboardData({
    required this.totalWorkouts,
    this.activeSession,
    required this.recentWorkouts,
    required this.weeklyActivity,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) => DashboardData(
        totalWorkouts: json['total_workouts'] ?? 0,
        activeSession: json['active_session'] != null
            ? WorkoutSession.fromJson(json['active_session'])
            : null,
        recentWorkouts: (json['recent_workouts'] as List<dynamic>? ?? [])
            .map((e) => WorkoutSessionSummary.fromJson(e as Map<String, dynamic>))
            .toList(),
        weeklyActivity: (json['weekly_activity'] as List<dynamic>? ?? [])
            .map((e) => WeeklyActivity.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class WeeklyActivity {
  final String weekStart;
  final int workoutCount;

  WeeklyActivity({required this.weekStart, required this.workoutCount});

  factory WeeklyActivity.fromJson(Map<String, dynamic> json) => WeeklyActivity(
        weekStart: json['week_start'],
        workoutCount: json['workout_count'] ?? 0,
      );
}

class ExerciseSetHistory {
  final String sessionId;
  final DateTime sessionDate;
  final int setNumber;
  final double? weightKg;
  final int? reps;
  final bool isCompleted;

  ExerciseSetHistory({
    required this.sessionId,
    required this.sessionDate,
    required this.setNumber,
    this.weightKg,
    this.reps,
    required this.isCompleted,
  });

  factory ExerciseSetHistory.fromJson(Map<String, dynamic> json) =>
      ExerciseSetHistory(
        sessionId: json['session_id'],
        sessionDate: DateTime.parse(json['session_date']).toLocal(),
        setNumber: json['set_number'],
        weightKg: (json['weight_kg'] as num?)?.toDouble(),
        reps: json['reps'],
        isCompleted: json['is_completed'] ?? false,
      );
}

class ExerciseProgress {
  final String exerciseId;
  final String exerciseName;
  final List<ExerciseSetHistory> history;
  final double? bestWeightKg;
  final int? bestReps;

  ExerciseProgress({
    required this.exerciseId,
    required this.exerciseName,
    required this.history,
    this.bestWeightKg,
    this.bestReps,
  });

  factory ExerciseProgress.fromJson(Map<String, dynamic> json) =>
      ExerciseProgress(
        exerciseId: json['exercise_id'],
        exerciseName: json['exercise_name'],
        history: (json['history'] as List<dynamic>? ?? [])
            .map((e) => ExerciseSetHistory.fromJson(e as Map<String, dynamic>))
            .toList(),
        bestWeightKg: (json['best_weight_kg'] as num?)?.toDouble(),
        bestReps: json['best_reps'],
      );
}
