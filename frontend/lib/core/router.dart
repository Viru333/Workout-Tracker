import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../screens/login_screen.dart';
import '../screens/home_screen.dart';
import '../screens/exercises_screen.dart';
import '../screens/routines_screen.dart';
import '../screens/workout_screen.dart';
import '../screens/history_screen.dart';
import '../screens/progress_screen.dart';
import 'models.dart';
import 'providers.dart';

class _AuthRefreshListenable extends ChangeNotifier {
  void notify() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final listenable = _AuthRefreshListenable();
  ref.listen<AuthState>(authProvider, (_, __) => listenable.notify());
  ref.onDispose(listenable.dispose);

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: listenable,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      if (auth.isLoading) return null;
      if (!auth.isAuthenticated && state.matchedLocation != '/login') return '/login';
      if (auth.isAuthenticated && state.matchedLocation == '/login') return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      ShellRoute(
        builder: (_, __, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
          GoRoute(
            path: '/exercises',
            builder: (_, __) => const ExercisesScreen(),
            routes: [
              GoRoute(
                path: ':exerciseId',
                builder: (_, s) => ExerciseDetailScreen(exerciseId: s.pathParameters['exerciseId']!),
              ),
            ],
          ),
          GoRoute(
            path: '/routines',
            builder: (_, __) => const RoutinesScreen(),
            routes: [
              GoRoute(
                path: ':routineId',
                builder: (_, s) => RoutineDetailScreen(routineId: s.pathParameters['routineId']!),
              ),
            ],
          ),
          GoRoute(
            path: '/history',
            builder: (_, __) => const HistoryScreen(),
            routes: [
              GoRoute(
                path: ':sessionId',
                builder: (_, s) => SessionDetailScreen(sessionId: s.pathParameters['sessionId']!),
              ),
            ],
          ),
          GoRoute(path: '/progress', builder: (_, __) => const ProgressScreen()),
        ],
      ),
      GoRoute(path: '/workout/active', builder: (_, __) => const ActiveWorkoutScreen()),
      GoRoute(
        path: '/workout/complete',
        builder: (_, s) => WorkoutCompleteScreen(session: s.extra as WorkoutSession?),
      ),
    ],
  );
});

class MainShell extends ConsumerWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  int _locationIndex(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc.startsWith('/routines') || loc.startsWith('/exercises')) return 1;
    if (loc.startsWith('/history')) return 2;
    if (loc.startsWith('/progress')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    if (auth.isLoading && !auth.isAuthenticated) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _locationIndex(context),
        onDestinationSelected: (i) => context.go(const ['/home', '/routines', '/history', '/progress'][i]),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.fitness_center_outlined), selectedIcon: Icon(Icons.fitness_center), label: 'Workout'),
          NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'Progress'),
        ],
      ),
    );
  }
}
