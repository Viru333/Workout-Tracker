import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:gym_tracker/core/providers/providers.dart';
import 'package:gym_tracker/core/models/models.dart';

final _sessionDetailProvider = FutureProvider.family<WorkoutSession, String>((ref, id) {
  return ref.watch(apiClientProvider).getWorkoutSession(id);
});

class SessionDetailScreen extends ConsumerWidget {
  final String sessionId;
  const SessionDetailScreen({super.key, required this.sessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(_sessionDetailProvider(sessionId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Detail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      body: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (session) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SessionHeader(session: session),
            const SizedBox(height: 16),
            Text('Exercises',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...session.workoutExercises.map((we) => _ExerciseSummary(we: we)),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Session?'),
        content: const Text('This will permanently delete this workout and all its data.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    // Note: We don't have a delete session endpoint in this MVP; just go back
    if (confirm == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session deletion coming in a future update')),
      );
    }
  }
}

class _SessionHeader extends StatelessWidget {
  final WorkoutSession session;
  const _SessionHeader({required this.session});

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(session.displayName,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(DateFormat('EEEE, MMMM d, y').format(session.startedAt)),
            const SizedBox(height: 12),
            Row(
              children: [
                _DetailItem(
                  icon: Icons.timer_outlined,
                  value: _formatDuration(session.duration),
                  label: 'Duration',
                ),
                _DetailItem(
                  icon: Icons.fitness_center,
                  value: '${session.workoutExercises.length}',
                  label: 'Exercises',
                ),
                _DetailItem(
                  icon: Icons.format_list_numbered,
                  value: '${session.workoutExercises.fold<int>(0, (s, we) => s + we.sets.length)}',
                  label: 'Total Sets',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _DetailItem({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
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
}

class _ExerciseSummary extends StatelessWidget {
  final WorkoutExercise we;
  const _ExerciseSummary({required this.we});

  @override
  Widget build(BuildContext context) {
    final completedSets = we.sets.where((s) => s.isCompleted).toList();
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(we.exerciseNameSnapshot,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${completedSets.length}/${we.sets.length} sets completed'),
        children: we.sets.map((s) => ListTile(
          dense: true,
          leading: Icon(
            s.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
            color: s.isCompleted ? Colors.green : Colors.grey,
            size: 20,
          ),
          title: Text('Set ${s.setNumber}: '
              '${s.weightKg != null ? "${s.weightKg} kg" : "-"} × '
              '${s.reps != null ? "${s.reps} reps" : "-"}'),
        )).toList(),
      ),
    );
  }
}
