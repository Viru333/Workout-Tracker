import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:gym_tracker/core/providers/providers.dart';
import 'package:gym_tracker/core/models/models.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(dashboardProvider);
    final exercisesAsync = ref.watch(exercisesProvider(null));

    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: dashAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (dash) => RefreshIndicator(
          onRefresh: () => ref.refresh(dashboardProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Weekly Activity Chart
              _WeeklyActivitySection(activity: dash.weeklyActivity),
              const SizedBox(height: 20),
              // Exercise Progress Picker
              exercisesAsync.when(
                loading: () => const CircularProgressIndicator(),
                error: (_, __) => const SizedBox.shrink(),
                data: (exercises) => _ExerciseProgressPicker(exercises: exercises),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklyActivitySection extends StatelessWidget {
  final List<WeeklyActivity> activity;
  const _WeeklyActivitySection({required this.activity});

  @override
  Widget build(BuildContext context) {
    if (activity.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Text('Complete workouts to see your weekly activity chart.'),
          ),
        ),
      );
    }

    final reversed = activity.reversed.toList();
    final maxCount = reversed.map((a) => a.workoutCount).reduce((a, b) => a > b ? a : b).toDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Weekly Activity',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: 160,
              child: BarChart(
                BarChartData(
                  maxY: (maxCount + 1),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    show: true,
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, _) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= reversed.length) return const SizedBox.shrink();
                          try {
                            final date = DateTime.parse(reversed[idx].weekStart.split('T').first);
                            return Text('${date.month}/${date.day}', style: const TextStyle(fontSize: 10));
                          } catch (_) {
                            return const SizedBox.shrink();
                          }
                        },
                      ),
                    ),
                  ),
                  barGroups: reversed.asMap().entries.map((e) => BarChartGroupData(
                    x: e.key,
                    barRods: [
                      BarChartRodData(
                        toY: e.value.workoutCount.toDouble(),
                        color: Theme.of(context).colorScheme.primary,
                        width: 16,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                  )).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseProgressPicker extends ConsumerStatefulWidget {
  final List<Exercise> exercises;
  const _ExerciseProgressPicker({required this.exercises});

  @override
  ConsumerState<_ExerciseProgressPicker> createState() => _ExerciseProgressPickerState();
}

class _ExerciseProgressPickerState extends ConsumerState<_ExerciseProgressPicker> {
  Exercise? _selected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Exercise Progress',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        DropdownButtonFormField<Exercise>(
          initialValue: _selected,
          decoration: const InputDecoration(labelText: 'Select Exercise'),
          isExpanded: true,
          items: widget.exercises
              .map((e) => DropdownMenuItem(value: e, child: Text(e.name, overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: (v) => setState(() => _selected = v),
        ),
        const SizedBox(height: 16),
        if (_selected != null)
          _ExerciseProgressChart(exerciseId: _selected!.id),
      ],
    );
  }
}

class _ExerciseProgressChart extends ConsumerWidget {
  final String exerciseId;
  const _ExerciseProgressChart({required this.exerciseId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = FutureProvider<ExerciseProgress>((ref) =>
        ref.watch(apiClientProvider).getExerciseProgress(exerciseId));

    return Consumer(builder: (context, ref, _) {
      final prog = ref.watch(progressAsync);
      return prog.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('Error: $e'),
        data: (progress) {
          if (progress.history.isEmpty) {
            return const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No data for this exercise yet.')),
              ),
            );
          }

          // Best set per session
          final Map<String, double> sessionBest = {};
          for (final h in progress.history) {
            if (h.weightKg != null && h.isCompleted) {
              final cur = sessionBest[h.sessionId] ?? 0;
              if (h.weightKg! > cur) sessionBest[h.sessionId] = h.weightKg!;
            }
          }
          final spots = sessionBest.values.toList().reversed.toList().asMap().entries
              .map((e) => FlSpot(e.key.toDouble(), e.value))
              .toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (progress.bestWeightKg != null)
                Card(
                  color: Colors.amber.shade50,
                  child: ListTile(
                    leading: const Icon(Icons.emoji_events, color: Colors.amber),
                    title: const Text('Personal Best'),
                    trailing: Text('${progress.bestWeightKg} kg',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  ),
                ),
              const SizedBox(height: 16),
              if (spots.length > 1)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      height: 160,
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
                  ),
                ),
            ],
          );
        },
      );
    });
  }
}
