import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:gym_tracker/core/providers/providers.dart';
import 'package:gym_tracker/core/models/models.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(workoutHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Workout History')),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error loading history'),
              TextButton(
                onPressed: () => ref.refresh(workoutHistoryProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (sessions) {
          if (sessions.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.history, size: 64),
                    SizedBox(height: 16),
                    Text('No completed workouts yet',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Text('Complete a workout to see your history here.'),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(workoutHistoryProvider.future),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: sessions.length,
              itemBuilder: (context, i) => _SessionCard(session: sessions[i]),
            ),
          );
        },
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final WorkoutSessionSummary session;
  const _SessionCard({required this.session});

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go('/history/${session.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(session.displayName,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  Text(
                    DateFormat('MMM d').format(session.startedAt),
                    style: TextStyle(color: cs.outline, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _Stat(icon: Icons.fitness_center, value: '${session.totalExercises}', label: 'exercises'),
                  const SizedBox(width: 16),
                  _Stat(icon: Icons.format_list_numbered, value: '${session.totalSets}', label: 'sets'),
                  const SizedBox(width: 16),
                  if (session.duration.inMinutes > 0)
                    _Stat(icon: Icons.timer_outlined, value: _formatDuration(session.duration), label: 'duration'),
                ],
              ),
              if (session.totalVolumeKg > 0) ...[
                const SizedBox(height: 4),
                Text('${session.totalVolumeKg.toStringAsFixed(0)} kg total volume',
                    style: TextStyle(color: cs.outline, fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _Stat({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Theme.of(context).colorScheme.outline),
        const SizedBox(width: 4),
        Text('$value $label', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.outline)),
      ],
    );
  }
}
