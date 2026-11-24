import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_tracker/core/providers/providers.dart';
import 'package:gym_tracker/core/models/models.dart';
import 'package:fl_chart/fl_chart.dart';

class ExerciseDetailScreen extends ConsumerWidget {
  final String exerciseId;
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercisesAsync = ref.watch(exercisesProvider(null));
    final progressAsync = FutureProvider<ExerciseProgress>((ref) =>
        ref.watch(apiClientProvider).getExerciseProgress(exerciseId));

    return Scaffold(
      appBar: AppBar(title: const Text('Exercise Detail')),
      body: exercisesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (exercises) {
          final exercise = exercises.cast<Exercise?>().firstWhere(
              (e) => e!.id == exerciseId, orElse: () => null);
          if (exercise == null) {
            return const Center(child: Text('Exercise not found'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _ExerciseHeader(exercise: exercise),
              const SizedBox(height: 20),
              Consumer(builder: (context, ref, _) {
                final progressFuture = ref.watch(progressAsync);
                return progressFuture.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const _NoProgressState(),
                  data: (progress) => _ProgressSection(progress: progress),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

class _ExerciseHeader extends StatelessWidget {
  final Exercise exercise;
  const _ExerciseHeader({required this.exercise});

  String _cap(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).replaceAll('_', ' ');

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(exercise.name,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                Chip(
                  label: Text(_cap(exercise.muscleGroup)),
                  avatar: const Icon(Icons.fitness_center, size: 16),
                ),
                Chip(label: Text(_cap(exercise.exerciseType))),
                if (exercise.equipment != null)
                  Chip(label: Text(exercise.equipment!)),
                if (exercise.isCustom)
                  Chip(
                    label: const Text('Custom'),
                    backgroundColor: cs.secondaryContainer,
                  ),
              ],
            ),
            if (exercise.description != null) ...[
              const SizedBox(height: 8),
              Text(exercise.description!),
            ],
          ],
        ),
      ),
    );
  }
}

class _NoProgressState extends StatelessWidget {
  const _NoProgressState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.bar_chart, size: 64),
            SizedBox(height: 16),
            Text('No progress data yet',
                style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Complete a workout with this exercise to see progress.'),
          ],
        ),
      ),
    );
  }
}

class _ProgressSection extends StatelessWidget {
  final ExerciseProgress progress;
  const _ProgressSection({required this.progress});

  @override
  Widget build(BuildContext context) {
    if (progress.history.isEmpty) return const _NoProgressState();

    // Build chart data: group by session, take max weight
    final sessionData = <String, double>{};
    for (final h in progress.history) {
      final key = h.sessionId;
      if (h.weightKg != null) {
        sessionData[key] = (sessionData[key] ?? 0).clamp(0, h.weightKg!).toDouble();
        if (h.weightKg! > sessionData[key]!) sessionData[key] = h.weightKg!;
      }
    }

    final spots = sessionData.values.toList().reversed.toList().asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), e.value))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (progress.bestWeightKg != null)
          Card(
            child: ListTile(
              leading: const Icon(Icons.emoji_events, color: Colors.amber),
              title: const Text('Personal Best'),
              trailing: Text(
                '${progress.bestWeightKg} kg',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),
        if (spots.length > 1) ...[
          Text('Weight Progress',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  )),
          const SizedBox(height: 8),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    barWidth: 3,
                    dotData: const FlDotData(show: true),
                    belowBarData: BarAreaData(show: true),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text('Recent Sets',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                )),
        const SizedBox(height: 8),
        ...progress.history.take(10).map((h) => ListTile(
              dense: true,
              title: Text('${h.weightKg ?? "-"} kg × ${h.reps ?? "-"} reps'),
              subtitle: Text(
                  '${h.sessionDate.day}/${h.sessionDate.month}/${h.sessionDate.year}'),
              trailing: Icon(
                h.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                color: h.isCompleted ? Colors.green : Colors.grey,
              ),
            )),
      ],
    );
  }
}
