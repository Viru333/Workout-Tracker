import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/models.dart';
import '../core/providers.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  String? _selectedExerciseId;

  @override
  Widget build(BuildContext context) {
    final dashAsync = ref.watch(dashboardProvider);
    final exercisesAsync = ref.watch(exercisesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: dashAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (dash) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(dashboardProvider);
            ref.invalidate(exercisesProvider);
            if (_selectedExerciseId != null) {
              ref.invalidate(exerciseProgressProvider(_selectedExerciseId!));
            }
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _weeklySection(context, dash?.weeklyActivity ?? []),
              const SizedBox(height: 20),
              Text('Exercise Progress', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              exercisesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const SizedBox.shrink(),
                data: (exercises) => DropdownButtonFormField<String>(
                  initialValue: exercises.any((e) => e.id == _selectedExerciseId) ? _selectedExerciseId : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Select Exercise'),
                  items: exercises
                      .map((e) => DropdownMenuItem(value: e.id, child: Text(e.name, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedExerciseId = v),
                ),
              ),
              const SizedBox(height: 16),
              if (_selectedExerciseId != null) _ExerciseChart(exerciseId: _selectedExerciseId!),
            ],
          ),
        ),
      ),
    );
  }

  Widget _weeklySection(BuildContext context, List<WeeklyActivity> activity) {
    if (activity.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('Complete workouts to see your weekly activity chart.')),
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
            Text('Weekly Activity', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: 160,
              child: BarChart(
                BarChartData(
                  maxY: maxCount + 1,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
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
                            final d = DateTime.parse(reversed[idx].weekStart.split('T').first);
                            return Text('${d.month}/${d.day}', style: const TextStyle(fontSize: 10));
                          } catch (_) {
                            return const SizedBox.shrink();
                          }
                        },
                      ),
                    ),
                  ),
                  barGroups: reversed
                      .asMap()
                      .entries
                      .map((e) => BarChartGroupData(
                            x: e.key,
                            barRods: [
                              BarChartRodData(
                                toY: e.value.workoutCount.toDouble(),
                                color: Theme.of(context).colorScheme.primary,
                                width: 16,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                              ),
                            ],
                          ))
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseChart extends ConsumerWidget {
  final String exerciseId;
  const _ExerciseChart({required this.exerciseId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prog = ref.watch(exerciseProgressProvider(exerciseId));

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

        final sessionBest = <String, double>{};
        for (final h in progress.history) {
          if (h.weightKg != null && h.isCompleted && h.weightKg! > (sessionBest[h.sessionId] ?? 0)) {
            sessionBest[h.sessionId] = h.weightKg!;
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
                color: Theme.of(context).colorScheme.secondaryContainer,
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
  }
}
