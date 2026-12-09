import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../core/providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(dashboardProvider);
    final activeSession = ref.watch(activeWorkoutProvider).valueOrNull;
    final user = ref.watch(authProvider.select((s) => s.user));
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hello, ${user?.name ?? 'Athlete'}! 💪'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Sign out?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
                  ],
                ),
              );
              if (ok == true) await ref.read(authProvider.notifier).logout();
            },
          ),
        ],
      ),
      body: dashAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 8),
              const Text('Could not load dashboard'),
              TextButton(onPressed: () => ref.invalidate(dashboardProvider), child: const Text('Retry')),
            ],
          ),
        ),
        data: (dash) {
          if (dash == null) return const Center(child: CircularProgressIndicator());
          final currentActive = activeSession ?? dash.activeSession;

          return RefreshIndicator(
            onRefresh: () => ref.refresh(dashboardProvider.future),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (currentActive != null)
                  Card(
                    color: cs.primaryContainer,
                    margin: const EdgeInsets.only(bottom: 16),
                    child: ListTile(
                      leading: Icon(Icons.play_circle_filled, color: cs.primary, size: 32),
                      title: const Text('Active Workout', style: TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(currentActive.displayName),
                      trailing: ElevatedButton(
                        onPressed: () => context.go('/workout/active'),
                        child: const Text('Resume'),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    _statCard(context, Icons.check_circle_outline, '${dash.totalWorkouts}', 'Total Workouts'),
                    const SizedBox(width: 12),
                    _statCard(
                      context,
                      Icons.calendar_today_outlined,
                      dash.weeklyActivity.isNotEmpty ? '${dash.weeklyActivity.first.workoutCount}' : '0',
                      'This Week',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => context.go(currentActive != null ? '/workout/active' : '/routines'),
                  icon: Icon(currentActive != null ? Icons.play_arrow : Icons.add),
                  label: Text(currentActive != null ? 'Resume Active Workout' : 'Start Workout'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
                const SizedBox(height: 20),
                if (dash.recentWorkouts.isNotEmpty) ...[
                  Text('Recent Workouts', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...dash.recentWorkouts.map((s) => Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: cs.primaryContainer,
                            child: Icon(Icons.fitness_center, color: cs.onPrimaryContainer, size: 20),
                          ),
                          title: Text(s.displayName),
                          subtitle: Text(DateFormat('MMM d, y').format(s.startedAt)),
                          trailing: Text('${s.totalSets} sets', style: Theme.of(context).textTheme.bodySmall),
                          onTap: () => context.go('/history/${s.id}'),
                        ),
                      )),
                  TextButton(onPressed: () => context.go('/history'), child: const Text('View all history →')),
                ] else
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(Icons.fitness_center, size: 64, color: cs.outline),
                        const SizedBox(height: 16),
                        Text('No workouts yet', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        const Text('Start your first workout to see your progress here.', textAlign: TextAlign.center),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statCard(BuildContext context, IconData icon, String value, String label) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: cs.primary, size: 28),
              const SizedBox(height: 8),
              Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
