import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../models/models.dart';

// ─── API Client Provider ──────────────────────────────────────────────────────

// The base URL is configured via --dart-define=API_BASE_URL=http://...
// For physical phone on LAN: http://YOUR_LAN_IP:8000
// For Android emulator: http://10.0.2.2:8000
const String _defaultBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000', // Android emulator default
);

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(baseUrl: _defaultBaseUrl);
});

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

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    User? user,
    String? error,
  }) =>
      AuthState(
        isAuthenticated: isAuthenticated ?? this.isAuthenticated,
        isLoading: isLoading ?? this.isLoading,
        user: user ?? this.user,
        error: error,
      );
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient _api;

  AuthNotifier(this._api) : super(const AuthState()) {
    _init();
  }

  Future<void> _init() async {
    state = state.copyWith(isLoading: true);
    final token = await _api.getToken();
    if (token != null) {
      try {
        final user = await _api.getMe();
        state = AuthState(isAuthenticated: true, user: user);
      } catch (_) {
        await _api.clearToken();
        state = const AuthState();
      }
    } else {
      state = const AuthState();
    }
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _api.login(email, password);
      final user = await _api.getMe();
      state = AuthState(isAuthenticated: true, user: user);
    } on ApiException catch (e) {
      state = AuthState(error: e.message);
    } catch (e) {
      state = AuthState(error: 'Connection error. Check the API URL and your network.');
    }
  }

  Future<void> logout() async {
    await _api.logout();
    state = const AuthState();
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(apiClientProvider));
});

// ─── Exercises Provider ───────────────────────────────────────────────────────

final exercisesProvider = FutureProvider.family<List<Exercise>, String?>((ref, search) async {
  final api = ref.watch(apiClientProvider);
  return api.getExercises(search: search);
});

// ─── Routines Provider ────────────────────────────────────────────────────────

final routinesProvider = FutureProvider<List<Routine>>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.getRoutines();
});

// ─── Active Workout Provider ──────────────────────────────────────────────────

final activeWorkoutProvider = StateNotifierProvider<ActiveWorkoutNotifier, AsyncValue<WorkoutSession?>>((ref) {
  return ActiveWorkoutNotifier(ref.watch(apiClientProvider));
});

class ActiveWorkoutNotifier extends StateNotifier<AsyncValue<WorkoutSession?>> {
  final ApiClient _api;

  ActiveWorkoutNotifier(this._api) : super(const AsyncValue.loading()) {
    refresh();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final session = await _api.getActiveWorkout();
      state = AsyncValue.data(session);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<WorkoutSession> startEmpty({String? name}) async {
    final session = await _api.startWorkout(name: name);
    state = AsyncValue.data(session);
    return session;
  }

  Future<WorkoutSession> startFromRoutine(String routineId) async {
    final session = await _api.startWorkout(sourceRoutineId: routineId);
    state = AsyncValue.data(session);
    return session;
  }

  Future<void> refreshSession(String sessionId) async {
    try {
      final session = await _api.getWorkoutSession(sessionId);
      state = AsyncValue.data(session);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<WorkoutSession> finishWorkout(String sessionId) async {
    final session = await _api.finishWorkout(sessionId);
    state = const AsyncValue.data(null);
    return session;
  }

  Future<void> discardWorkout(String sessionId) async {
    await _api.discardWorkout(sessionId);
    state = const AsyncValue.data(null);
  }

  Future<void> addExercise(String sessionId, String exerciseId) async {
    await _api.addExerciseToWorkout(sessionId: sessionId, exerciseId: exerciseId);
    await refreshSession(sessionId);
  }

  Future<void> removeExercise(String sessionId, String weId) async {
    await _api.removeExerciseFromWorkout(sessionId, weId);
    await refreshSession(sessionId);
  }

  Future<ExerciseSet> addSet({
    required String sessionId,
    required String weId,
    required int setNumber,
    double? weightKg,
    int? reps,
    bool isCompleted = false,
  }) async {
    final set = await _api.addSet(
      sessionId: sessionId,
      weId: weId,
      setNumber: setNumber,
      weightKg: weightKg,
      reps: reps,
      isCompleted: isCompleted,
    );
    await refreshSession(sessionId);
    return set;
  }

  Future<ExerciseSet> updateSet({
    required String sessionId,
    required String weId,
    required String setId,
    double? weightKg,
    int? reps,
    bool? isCompleted,
  }) async {
    final set = await _api.updateSet(
      sessionId: sessionId,
      weId: weId,
      setId: setId,
      weightKg: weightKg,
      reps: reps,
      isCompleted: isCompleted,
    );
    await refreshSession(sessionId);
    return set;
  }

  Future<void> deleteSet(String sessionId, String weId, String setId) async {
    await _api.deleteSet(sessionId, weId, setId);
    await refreshSession(sessionId);
  }
}

// ─── History Provider ─────────────────────────────────────────────────────────

final workoutHistoryProvider = FutureProvider<List<WorkoutSessionSummary>>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.getWorkoutHistory();
});

// ─── Dashboard Provider ───────────────────────────────────────────────────────

final dashboardProvider = FutureProvider<DashboardData>((ref) async {
  final api = ref.watch(apiClientProvider);
  return api.getDashboard();
});
