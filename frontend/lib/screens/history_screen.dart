import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../core/providers.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  String _fmt(Duration d) => d.inHours > 0 ? '${d.inHours}h ${d.inMinutes % 60}m' : '${d.inMinutes % 60}m';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(workoutHistoryProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Workout History')),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Error loading history'),
              TextButton(onPressed: () => ref.invalidate(workoutHistoryProvider), child: const Text('Retry')),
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
                    Text('No completed workouts yet', style: TextStyle(fontWeight: FontWeight.bold)),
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
              itemBuilder: (_, i) {
                final s = sessions[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => context.go('/history/${s.id}'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(s.displayName, style: const TextStyle(fontWeight: FontWeight.bold))),
                              Text(DateFormat('MMM d').format(s.startedAt), style: TextStyle(color: cs.outline, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _stat(cs, Icons.fitness_center, '${s.totalExercises} exercises'),
                              const SizedBox(width: 16),
                              _stat(cs, Icons.format_list_numbered, '${s.totalSets} sets'),
                              if (s.duration.inMinutes > 0) ...[
                                const SizedBox(width: 16),
                                _stat(cs, Icons.timer_outlined, _fmt(s.duration)),
                              ],
                            ],
                          ),
                          if (s.totalVolumeKg > 0) ...[
                            const SizedBox(height: 4),
                            Text('${s.totalVolumeKg.toStringAsFixed(0)} kg total volume',
                                style: TextStyle(color: cs.outline, fontSize: 12)),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _stat(ColorScheme cs, IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: cs.outline),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(fontSize: 12, color: cs.outline)),
        ],
      );
}

class SessionDetailScreen extends ConsumerWidget {
  final String sessionId;
  const SessionDetailScreen({super.key, required this.sessionId});

  String _fmt(Duration d) => d.inHours > 0 ? '${d.inHours}h ${d.inMinutes % 60}m' : '${d.inMinutes % 60}m';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(sessionDetailProvider(sessionId));

    return Scaffold(
      appBar: AppBar(title: const Text('Session Detail')),
      body: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (s) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.displayName, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(DateFormat('EEEE, MMMM d, y').format(s.startedAt)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _detailItem(context, Icons.timer_outlined, _fmt(s.duration), 'Duration'),
                        _detailItem(context, Icons.fitness_center, '${s.workoutExercises.length}', 'Exercises'),
                        _detailItem(
                          context,
                          Icons.format_list_numbered,
                          '${s.workoutExercises.fold<int>(0, (sum, we) => sum + we.sets.length)}',
                          'Total Sets',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Exercises', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...s.workoutExercises.map((we) {
              final doneCount = we.sets.where((set) => set.isCompleted).length;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  title: Text(we.exerciseNameSnapshot, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('$doneCount/${we.sets.length} sets completed'),
                  children: we.sets
                      .map((set) => ListTile(
                            dense: true,
                            leading: Icon(
                              set.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: set.isCompleted ? Colors.green : Colors.grey,
                              size: 20,
                            ),
                            title: Text('Set ${set.setNumber}: ${set.weightKg != null ? "${set.weightKg} kg" : "-"} × ${set.reps != null ? "${set.reps} reps" : "-"}'),
                          ))
                      .toList(),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _detailItem(BuildContext context, IconData icon, String value, String label) => Expanded(
        child: Column(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
}
