import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'api_client.dart';
import 'models.dart';

const String _defaultBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(baseUrl: _defaultBaseUrl));

// ─── Auth State ──────────────────────────────────────────────────────────────

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final User? user;
  final String? error;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.user,
    this.error,
  });

  AuthState copyWith({bool? isAuthenticated, bool? isLoading, User? user, String? error}) =>
      AuthState(
        isAuthenticated: isAuthenticated ?? this.isAuthenticated,
        isLoading: isLoading ?? this.isLoading,
        user: user ?? this.user,
        error: error,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient _api;

  AuthNotifier(this._api) : super(const AuthState(isLoading: true)) {
    _init();
  }

  Future<void> _init() async {
    final token = await _api.getToken();
    if (token != null) {
      try {
        final user = await _api.getMe();
        state = AuthState(isAuthenticated: true, user: user);
        return;
      } catch (_) {
        await _api.clearToken();
      }
    }
    state = const AuthState();
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _api.login(email, password);
      final user = await _api.getMe();
      state = AuthState(isAuthenticated: true, user: user);
    } on ApiException catch (e) {
      state = AuthState(error: e.message);
    } catch (_) {
      state = const AuthState(error: 'Connection error. Check the API URL and your network.');
    }
  }

  Future<void> logout() async {
    await _api.logout();
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref.watch(apiClientProvider)),
);

/// Emits the authenticated user's ID (or null when signed out).
/// Watching this ensures all data providers auto-fetch on login and clear on logout.
final _authUserIdProvider = Provider<String?>(
  (ref) => ref.watch(authProvider.select((s) => s.isAuthenticated ? s.user?.id : null)),
);

// ─── Reactive Data Providers ─────────────────────────────────────────────────

final exercisesProvider = FutureProvider<List<Exercise>>((ref) async {
  if (ref.watch(_authUserIdProvider) == null) return [];
  return ref.watch(apiClientProvider).getExercises();
});

final routinesProvider = FutureProvider<List<Routine>>((ref) async {
  if (ref.watch(_authUserIdProvider) == null) return [];
  return ref.watch(apiClientProvider).getRoutines();
});

final routineDetailProvider = FutureProvider.family<Routine, String>((ref, id) async {
  if (ref.watch(_authUserIdProvider) == null) throw ApiException('Not authenticated');
  return ref.watch(apiClientProvider).getRoutine(id);
});

final workoutHistoryProvider = FutureProvider<List<WorkoutSessionSummary>>((ref) async {
  if (ref.watch(_authUserIdProvider) == null) return [];
  return ref.watch(apiClientProvider).getWorkoutHistory();
});

final sessionDetailProvider = FutureProvider.family<WorkoutSession, String>((ref, id) async {
  if (ref.watch(_authUserIdProvider) == null) throw ApiException('Not authenticated');
  return ref.watch(apiClientProvider).getWorkoutSession(id);
});

final dashboardProvider = FutureProvider<DashboardData?>((ref) async {
  if (ref.watch(_authUserIdProvider) == null) return null;
  return ref.watch(apiClientProvider).getDashboard();
});

final exerciseProgressProvider = FutureProvider.family<ExerciseProgress, String>((ref, id) async {
  if (ref.watch(_authUserIdProvider) == null) throw ApiException('Not authenticated');
  return ref.watch(apiClientProvider).getExerciseProgress(id);
});

// ─── Active Workout Notifier ─────────────────────────────────────────────────

final activeWorkoutProvider = AsyncNotifierProvider<ActiveWorkoutNotifier, WorkoutSession?>(
  ActiveWorkoutNotifier.new,
);

class ActiveWorkoutNotifier extends AsyncNotifier<WorkoutSession?> {
  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<WorkoutSession?> build() async {
    if (ref.watch(_authUserIdProvider) == null) return null;
    return _api.getActiveWorkout();
  }

  Future<WorkoutSession> startEmpty({String? name}) async {
    final session = await _api.startWorkout(name: name);
    state = AsyncData(session);
    ref.invalidate(dashboardProvider);
    return session;
  }

  Future<WorkoutSession> startFromRoutine(String routineId) async {
    final session = await _api.startWorkout(sourceRoutineId: routineId);
    state = AsyncData(session);
    ref.invalidate(dashboardProvider);
    return session;
  }

  Future<void> _reload(String sessionId) async {
    state = AsyncData(await _api.getWorkoutSession(sessionId));
    ref.invalidate(dashboardProvider);
  }

  Future<WorkoutSession> finishWorkout(String sessionId) async {
    final session = await _api.finishWorkout(sessionId);
    state = const AsyncData(null);
    ref.invalidate(dashboardProvider);
    ref.invalidate(workoutHistoryProvider);
    ref.invalidate(exerciseProgressProvider);
    ref.invalidate(sessionDetailProvider(sessionId));
    return session;
  }

  Future<void> discardWorkout(String sessionId) async {
    await _api.discardWorkout(sessionId);
    state = const AsyncData(null);
    ref.invalidate(dashboardProvider);
  }

  Future<void> addExercise(String sessionId, String exerciseId, {int orderIndex = 0}) async {
    await _api.addExerciseToWorkout(
      sessionId: sessionId,
      exerciseId: exerciseId,
      orderIndex: orderIndex,
    );
    await _reload(sessionId);
  }

  Future<void> removeExercise(String sessionId, String weId) async {
    await _api.removeExerciseFromWorkout(sessionId, weId);
    await _reload(sessionId);
  }

  Future<void> addSet({
    required String sessionId,
    required String weId,
    required int setNumber,
    double? weightKg,
    int? reps,
    bool isCompleted = false,
  }) async {
    await _api.addSet(
      sessionId: sessionId,
      weId: weId,
      setNumber: setNumber,
      weightKg: weightKg,
      reps: reps,
      isCompleted: isCompleted,
    );
    await _reload(sessionId);
  }

  Future<void> updateSet({
    required String sessionId,
    required String weId,
    required String setId,
    double? weightKg,
    int? reps,
    bool? isCompleted,
  }) async {
    await _api.updateSet(
      sessionId: sessionId,
      weId: weId,
      setId: setId,
      weightKg: weightKg,
      reps: reps,
      isCompleted: isCompleted,
    );
    await _reload(sessionId);
  }

  Future<void> deleteSet(String sessionId, String weId, String setId) async {
    await _api.deleteSet(sessionId, weId, setId);
    await _reload(sessionId);
  }
}

// ─── Centralized Mutations (Auto-Invalidate Dependent Providers) ──────────────

final actionsProvider = Provider<AppActions>((ref) => AppActions(ref));

class AppActions {
  final Ref _ref;
  AppActions(this._ref);
  ApiClient get _api => _ref.read(apiClientProvider);

  Future<void> createExercise({
    required String name,
    required String muscleGroup,
    required String exerciseType,
    String? equipment,
    String? description,
  }) async {
    await _api.createExercise(
      name: name,
      muscleGroup: muscleGroup,
      exerciseType: exerciseType,
      equipment: equipment,
      description: description,
    );
    _ref.invalidate(exercisesProvider);
  }

  Future<void> createRoutine({required String name, String? description}) async {
    await _api.createRoutine(name: name, description: description);
    _ref.invalidate(routinesProvider);
  }

  Future<void> deleteRoutine(String id) async {
    await _api.deleteRoutine(id);
    _ref.invalidate(routinesProvider);
  }

  Future<void> addExerciseToRoutine({
    required String routineId,
    required String exerciseId,
    required int orderIndex,
    int plannedSets = 3,
    int? targetReps,
  }) async {
    await _api.addExerciseToRoutine(
      routineId: routineId,
      exerciseId: exerciseId,
      orderIndex: orderIndex,
      plannedSets: plannedSets,
      targetReps: targetReps,
    );
    _ref.invalidate(routineDetailProvider(routineId));
    _ref.invalidate(routinesProvider);
  }

  Future<void> removeExerciseFromRoutine(String routineId, String reId) async {
    await _api.removeExerciseFromRoutine(routineId, reId);
    _ref.invalidate(routineDetailProvider(routineId));
    _ref.invalidate(routinesProvider);
  }
}
