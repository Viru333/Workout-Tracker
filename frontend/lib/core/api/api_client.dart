import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  final Dio _dio;
  final FlutterSecureStorage _storage;

  static const _tokenKey = 'auth_token';

  ApiClient({required String baseUrl})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
          headers: {'Content-Type': 'application/json'},
        )),
        _storage = const FlutterSecureStorage() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: _tokenKey);
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) {
        handler.next(error);
      },
    ));
  }

  Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clearToken() async {
    await _storage.delete(key: _tokenKey);
  }

  Future<String?> getToken() async {
    return _storage.read(key: _tokenKey);
  }

  T _handleError<T>(DioException e) {
    final statusCode = e.response?.statusCode;
    final detail = e.response?.data?['detail'];
    final message = detail is String
        ? detail
        : e.message ?? 'Network error occurred';
    throw ApiException(message, statusCode: statusCode);
  }

  // ─── Auth ─────────────────────────────────────────────────────────────────

  Future<String> login(String email, String password) async {
    try {
      final response = await _dio.post('/api/v1/auth/login', data: {
        'email': email,
        'password': password,
      });
      final token = response.data['access_token'] as String;
      await saveToken(token);
      return token;
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<User> getMe() async {
    try {
      final response = await _dio.get('/api/v1/auth/me');
      return User.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> logout() async {
    await clearToken();
  }

  // ─── Health ───────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> healthCheck() async {
    final response = await _dio.get('/health');
    return response.data as Map<String, dynamic>;
  }

  // ─── Exercises ────────────────────────────────────────────────────────────

  Future<List<Exercise>> getExercises({
    String? search,
    String? muscleGroup,
    String? exerciseType,
    int skip = 0,
    int limit = 100,
  }) async {
    try {
      final response = await _dio.get('/api/v1/exercises', queryParameters: {
        if (search != null && search.isNotEmpty) 'search': search,
        if (muscleGroup != null) 'muscle_group': muscleGroup,
        if (exerciseType != null) 'exercise_type': exerciseType,
        'skip': skip,
        'limit': limit,
      });
      return (response.data as List<dynamic>)
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<Exercise> createExercise({
    required String name,
    required String muscleGroup,
    required String exerciseType,
    String? equipment,
    String? description,
  }) async {
    try {
      final response = await _dio.post('/api/v1/exercises', data: {
        'name': name,
        'muscle_group': muscleGroup,
        'exercise_type': exerciseType,
        if (equipment != null) 'equipment': equipment,
        if (description != null) 'description': description,
      });
      return Exercise.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  // ─── Routines ─────────────────────────────────────────────────────────────

  Future<List<Routine>> getRoutines() async {
    try {
      final response = await _dio.get('/api/v1/routines');
      return (response.data as List<dynamic>)
          .map((e) => Routine.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<Routine> createRoutine({
    required String name,
    String? description,
  }) async {
    try {
      final response = await _dio.post('/api/v1/routines', data: {
        'name': name,
        if (description != null) 'description': description,
      });
      return Routine.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<Routine> getRoutine(String routineId) async {
    try {
      final response = await _dio.get('/api/v1/routines/$routineId');
      return Routine.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> deleteRoutine(String routineId) async {
    try {
      await _dio.delete('/api/v1/routines/$routineId');
    } on DioException catch (e) {
      _handleError(e);
    }
  }

  Future<void> addExerciseToRoutine({
    required String routineId,
    required String exerciseId,
    required int orderIndex,
    int plannedSets = 3,
    int? targetReps,
  }) async {
    try {
      await _dio.post('/api/v1/routines/$routineId/exercises', data: {
        'exercise_id': exerciseId,
        'order_index': orderIndex,
        'planned_sets': plannedSets,
        if (targetReps != null) 'target_reps': targetReps,
      });
    } on DioException catch (e) {
      _handleError(e);
    }
  }

  Future<void> removeExerciseFromRoutine(String routineId, String reId) async {
    try {
      await _dio.delete('/api/v1/routines/$routineId/exercises/$reId');
    } on DioException catch (e) {
      _handleError(e);
    }
  }

  // ─── Workouts ─────────────────────────────────────────────────────────────

  Future<WorkoutSession> startWorkout({
    String? sourceRoutineId,
    String? name,
  }) async {
    try {
      final response = await _dio.post('/api/v1/workouts/start', data: {
        if (sourceRoutineId != null) 'source_routine_id': sourceRoutineId,
        if (name != null) 'name': name,
      });
      return WorkoutSession.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<WorkoutSession?> getActiveWorkout() async {
    try {
      final response = await _dio.get('/api/v1/workouts/active');
      if (response.data == null) return null;
      return WorkoutSession.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<WorkoutSession> getWorkoutSession(String sessionId) async {
    try {
      final response = await _dio.get('/api/v1/workouts/$sessionId');
      return WorkoutSession.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<WorkoutSession> finishWorkout(String sessionId) async {
    try {
      final response = await _dio.post('/api/v1/workouts/$sessionId/finish');
      return WorkoutSession.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> discardWorkout(String sessionId) async {
    try {
      await _dio.delete('/api/v1/workouts/$sessionId/discard');
    } on DioException catch (e) {
      _handleError(e);
    }
  }

  Future<WorkoutExercise> addExerciseToWorkout({
    required String sessionId,
    required String exerciseId,
    int orderIndex = 0,
  }) async {
    try {
      final response = await _dio.post(
          '/api/v1/workouts/$sessionId/exercises',
          data: {'exercise_id': exerciseId, 'order_index': orderIndex});
      return WorkoutExercise.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> removeExerciseFromWorkout(String sessionId, String weId) async {
    try {
      await _dio.delete('/api/v1/workouts/$sessionId/exercises/$weId');
    } on DioException catch (e) {
      _handleError(e);
    }
  }

  Future<ExerciseSet> addSet({
    required String sessionId,
    required String weId,
    required int setNumber,
    double? weightKg,
    int? reps,
    bool isCompleted = false,
  }) async {
    try {
      final response = await _dio.post(
          '/api/v1/workouts/$sessionId/exercises/$weId/sets',
          data: {
            'set_number': setNumber,
            if (weightKg != null) 'weight_kg': weightKg,
            if (reps != null) 'reps': reps,
            'is_completed': isCompleted,
          });
      return ExerciseSet.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<ExerciseSet> updateSet({
    required String sessionId,
    required String weId,
    required String setId,
    double? weightKg,
    int? reps,
    bool? isCompleted,
  }) async {
    try {
      final response = await _dio.put(
          '/api/v1/workouts/$sessionId/exercises/$weId/sets/$setId',
          data: {
            if (weightKg != null) 'weight_kg': weightKg,
            if (reps != null) 'reps': reps,
            if (isCompleted != null) 'is_completed': isCompleted,
          });
      return ExerciseSet.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> deleteSet(String sessionId, String weId, String setId) async {
    try {
      await _dio.delete('/api/v1/workouts/$sessionId/exercises/$weId/sets/$setId');
    } on DioException catch (e) {
      _handleError(e);
    }
  }

  Future<List<WorkoutSessionSummary>> getWorkoutHistory({
    int skip = 0,
    int limit = 20,
  }) async {
    try {
      final response = await _dio.get('/api/v1/workouts/history',
          queryParameters: {'skip': skip, 'limit': limit});
      return (response.data as List<dynamic>)
          .map((e) => WorkoutSessionSummary.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<DashboardData> getDashboard() async {
    try {
      final response = await _dio.get('/api/v1/workouts/dashboard');
      return DashboardData.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<ExerciseProgress> getExerciseProgress(String exerciseId) async {
    try {
      final response = await _dio.get('/api/v1/workouts/progress/exercise/$exerciseId');
      return ExerciseProgress.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _handleError(e);
      rethrow;
    }
  }
}
