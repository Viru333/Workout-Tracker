import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:gym_tracker/core/providers/providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(dashboardProvider);
    final authState = ref.watch(authProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hello, ${authState.user?.name ?? 'Athlete'}! 💪'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Sign out?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel')),
                    TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Sign out')),
                  ],
                ),
              );
              if (confirm == true) {
                ref.read(authProvider.notifier).logout();
              }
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
              Text('Could not load dashboard'),
              TextButton(
                onPressed: () => ref.refresh(dashboardProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (dash) => RefreshIndicator(
          onRefresh: () => ref.refresh(dashboardProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Active Session Banner
              if (dash.activeSession != null)
                _ActiveSessionCard(
                    sessionId: dash.activeSession!.id,
                    sessionName: dash.activeSession!.displayName),

              // Stats Row
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.check_circle_outline,
                      value: '${dash.totalWorkouts}',
                      label: 'Total Workouts',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.calendar_today_outlined,
                      value: dash.weeklyActivity.isNotEmpty
                          ? '${dash.weeklyActivity.first.workoutCount}'
                          : '0',
                      label: 'This Week',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Start Workout Button
              ElevatedButton.icon(
                onPressed: () => context.go('/routines'),
                icon: const Icon(Icons.add),
                label: const Text('Start Workout'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              const SizedBox(height: 20),

              // Recent Workouts
              if (dash.recentWorkouts.isNotEmpty) ...[
                Text('Recent Workouts',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        )),
                const SizedBox(height: 8),
                ...dash.recentWorkouts.map((session) => Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: cs.primaryContainer,
                          child: Icon(Icons.fitness_center,
                              color: cs.onPrimaryContainer, size: 20),
                        ),
                        title: Text(session.displayName),
                        subtitle: Text(
                          DateFormat('MMM d, y').format(session.startedAt),
                        ),
                        trailing: Text(
                          '${session.totalSets} sets',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        onTap: () => context.go('/history/${session.id}'),
                      ),
                    )),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => context.go('/history'),
                  child: const Text('View all history →'),
                ),
              ] else
                const _EmptyState(
                  icon: Icons.fitness_center,
                  title: 'No workouts yet',
                  subtitle: 'Start your first workout to see your progress here.',
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActiveSessionCard extends StatelessWidget {
  final String sessionId;
  final String sessionName;
  const _ActiveSessionCard({required this.sessionId, required this.sessionName});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.primaryContainer,
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        leading: Icon(Icons.play_circle_filled, color: cs.primary, size: 32),
        title: Text('Active Workout', style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(sessionName),
        trailing: ElevatedButton(
          onPressed: () => context.go('/workout/active'),
          child: const Text('Resume'),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _StatCard({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: cs.primary, size: 28),
            const SizedBox(height: 8),
            Text(value,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _EmptyState(
      {required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(icon, size: 64, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 16),
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
