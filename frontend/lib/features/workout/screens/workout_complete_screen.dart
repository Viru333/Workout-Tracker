import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_tracker/core/models/models.dart';

class WorkoutCompleteScreen extends StatelessWidget {
  final WorkoutSession? session;
  const WorkoutCompleteScreen({super.key, this.session});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = session;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, size: 80, color: Colors.green.shade400),
                const SizedBox(height: 20),
                Text('Workout Complete!',
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (s != null) ...[
                  Text(s.displayName,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 20),
                  _SummaryRow(
                    icon: Icons.timer_outlined,
                    label: 'Duration',
                    value: _formatDuration(s.duration),
                  ),
                  _SummaryRow(
                    icon: Icons.fitness_center,
                    label: 'Exercises',
                    value: '${s.workoutExercises.length}',
                  ),
                  _SummaryRow(
                    icon: Icons.format_list_numbered,
                    label: 'Total Sets',
                    value: '${s.workoutExercises.fold<int>(0, (sum, we) => sum + we.sets.length)}',
                  ),
                ],
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () => context.go('/history'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  child: const Text('View History'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => context.go('/home'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  child: const Text('Go Home'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _SummaryRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Text(label, style: Theme.of(context).textTheme.bodyLarge),
          const Spacer(),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
