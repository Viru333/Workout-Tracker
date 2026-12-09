import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const _tokenKey = 'auth_token';

  ApiClient({required String baseUrl})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
          headers: {'Content-Type': 'application/json'},
        )) {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: _tokenKey);
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        handler.next(options);
      },
    ));
  }

  Future<String?> getToken() => _storage.read(key: _tokenKey);
  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<T> _call<T>(Future<Response<dynamic>> Function() req, T Function(dynamic) parse) async {
    try {
      final res = await req();
      return parse(res.data);
    } on DioException catch (e) {
      final detail = e.response?.data is Map ? e.response?.data['detail'] : null;
      throw ApiException(
        detail is String ? detail : (e.message ?? 'Network error occurred'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  // Auth
  Future<String> login(String email, String password) => _call(
        () => _dio.post('/api/v1/auth/login', data: {'email': email, 'password': password}),
        (d) async {
          final token = d['access_token'] as String;
          await _storage.write(key: _tokenKey, value: token);
          return token;
        },
      ).then((f) => f);

  Future<User> getMe() => _call(
        () => _dio.get('/api/v1/auth/me'),
        (d) => User.fromJson(d as Map<String, dynamic>),
      );

  Future<void> logout() => clearToken();

  // Exercises
  Future<List<Exercise>> getExercises({String? search, int limit = 200}) => _call(
        () => _dio.get('/api/v1/exercises', queryParameters: {
          if (search != null && search.isNotEmpty) 'search': search,
          'limit': limit,
        }),
        (d) => (d as List).map((e) => Exercise.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Future<Exercise> createExercise({
    required String name,
    required String muscleGroup,
    required String exerciseType,
    String? equipment,
    String? description,
  }) =>
      _call(
        () => _dio.post('/api/v1/exercises', data: {
          'name': name,
          'muscle_group': muscleGroup,
          'exercise_type': exerciseType,
          if (equipment != null) 'equipment': equipment,
          if (description != null) 'description': description,
        }),
        (d) => Exercise.fromJson(d as Map<String, dynamic>),
      );

  // Routines
  Future<List<Routine>> getRoutines() => _call(
        () => _dio.get('/api/v1/routines'),
        (d) => (d as List).map((e) => Routine.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Future<Routine> getRoutine(String id) => _call(
        () => _dio.get('/api/v1/routines/$id'),
        (d) => Routine.fromJson(d as Map<String, dynamic>),
      );

  Future<Routine> createRoutine({required String name, String? description}) => _call(
        () => _dio.post('/api/v1/routines', data: {
          'name': name,
          if (description != null) 'description': description,
        }),
        (d) => Routine.fromJson(d as Map<String, dynamic>),
      );

  Future<void> deleteRoutine(String id) =>
      _call(() => _dio.delete('/api/v1/routines/$id'), (_) {});

  Future<void> addExerciseToRoutine({
    required String routineId,
    required String exerciseId,
    required int orderIndex,
    int plannedSets = 3,
    int? targetReps,
  }) =>
      _call(
        () => _dio.post('/api/v1/routines/$routineId/exercises', data: {
          'exercise_id': exerciseId,
          'order_index': orderIndex,
          'planned_sets': plannedSets,
          if (targetReps != null) 'target_reps': targetReps,
        }),
        (_) {},
      );

  Future<void> removeExerciseFromRoutine(String routineId, String reId) => _call(
        () => _dio.delete('/api/v1/routines/$routineId/exercises/$reId'),
        (_) {},
      );

  // Workouts
  Future<WorkoutSession> startWorkout({String? sourceRoutineId, String? name}) => _call(
        () => _dio.post('/api/v1/workouts/start', data: {
          if (sourceRoutineId != null) 'source_routine_id': sourceRoutineId,
          if (name != null) 'name': name,
        }),
        (d) => WorkoutSession.fromJson(d as Map<String, dynamic>),
      );

  Future<WorkoutSession?> getActiveWorkout() => _call(
        () => _dio.get('/api/v1/workouts/active'),
        (d) => d == null ? null : WorkoutSession.fromJson(d as Map<String, dynamic>),
      );

  Future<WorkoutSession> getWorkoutSession(String id) => _call(
        () => _dio.get('/api/v1/workouts/$id'),
        (d) => WorkoutSession.fromJson(d as Map<String, dynamic>),
      );

  Future<WorkoutSession> finishWorkout(String id) => _call(
        () => _dio.post('/api/v1/workouts/$id/finish'),
        (d) => WorkoutSession.fromJson(d as Map<String, dynamic>),
      );

  Future<void> discardWorkout(String id) =>
      _call(() => _dio.delete('/api/v1/workouts/$id/discard'), (_) {});

  Future<WorkoutExercise> addExerciseToWorkout({
    required String sessionId,
    required String exerciseId,
    int orderIndex = 0,
  }) =>
      _call(
        () => _dio.post('/api/v1/workouts/$sessionId/exercises', data: {
          'exercise_id': exerciseId,
          'order_index': orderIndex,
        }),
        (d) => WorkoutExercise.fromJson(d as Map<String, dynamic>),
      );

  Future<void> removeExerciseFromWorkout(String sessionId, String weId) => _call(
        () => _dio.delete('/api/v1/workouts/$sessionId/exercises/$weId'),
        (_) {},
      );

  Future<ExerciseSet> addSet({
    required String sessionId,
    required String weId,
    required int setNumber,
    double? weightKg,
    int? reps,
    bool isCompleted = false,
  }) =>
      _call(
        () => _dio.post('/api/v1/workouts/$sessionId/exercises/$weId/sets', data: {
          'set_number': setNumber,
          if (weightKg != null) 'weight_kg': weightKg,
          if (reps != null) 'reps': reps,
          'is_completed': isCompleted,
        }),
        (d) => ExerciseSet.fromJson(d as Map<String, dynamic>),
      );

  Future<ExerciseSet> updateSet({
    required String sessionId,
    required String weId,
    required String setId,
    double? weightKg,
    int? reps,
    bool? isCompleted,
  }) =>
      _call(
        () => _dio.put('/api/v1/workouts/$sessionId/exercises/$weId/sets/$setId', data: {
          if (weightKg != null) 'weight_kg': weightKg,
          if (reps != null) 'reps': reps,
          if (isCompleted != null) 'is_completed': isCompleted,
        }),
        (d) => ExerciseSet.fromJson(d as Map<String, dynamic>),
      );

  Future<void> deleteSet(String sessionId, String weId, String setId) => _call(
        () => _dio.delete('/api/v1/workouts/$sessionId/exercises/$weId/sets/$setId'),
        (_) {},
      );

  Future<List<WorkoutSessionSummary>> getWorkoutHistory({int skip = 0, int limit = 50}) =>
      _call(
        () => _dio.get('/api/v1/workouts/history', queryParameters: {'skip': skip, 'limit': limit}),
        (d) => (d as List).map((e) => WorkoutSessionSummary.fromJson(e as Map<String, dynamic>)).toList(),
      );

  Future<DashboardData> getDashboard() => _call(
        () => _dio.get('/api/v1/workouts/dashboard'),
        (d) => DashboardData.fromJson(d as Map<String, dynamic>),
      );

  Future<ExerciseProgress> getExerciseProgress(String exerciseId) => _call(
        () => _dio.get('/api/v1/workouts/progress/exercise/$exerciseId'),
        (d) => ExerciseProgress.fromJson(d as Map<String, dynamic>),
      );
}
