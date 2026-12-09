import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../core/providers.dart';

class ExercisesScreen extends ConsumerStatefulWidget {
  const ExercisesScreen({super.key});

  @override
  ConsumerState<ExercisesScreen> createState() => _ExercisesScreenState();
}

class _ExercisesScreenState extends ConsumerState<ExercisesScreen> {
  String _search = '';
  String? _muscle;

  static const _muscles = [
    'chest', 'back', 'shoulders', 'biceps', 'triceps',
    'quadriceps', 'hamstrings', 'glutes', 'calves', 'core',
  ];

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).replaceAll('_', ' ');

  @override
  Widget build(BuildContext context) {
    final exercisesAsync = ref.watch(exercisesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exercise Library'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: () => _showCreateDialog(context)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(hintText: 'Search exercises...', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('All'),
                    selected: _muscle == null,
                    onSelected: (_) => setState(() => _muscle = null),
                  ),
                ),
                ..._muscles.map((m) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(_cap(m)),
                        selected: _muscle == m,
                        onSelected: (_) => setState(() => _muscle = _muscle == m ? null : m),
                      ),
                    )),
              ],
            ),
          ),
          Expanded(
            child: exercisesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (exercises) {
                final filtered = exercises.where((e) {
                  if (_muscle != null && e.muscleGroup != _muscle) return false;
                  if (_search.isNotEmpty && !e.name.toLowerCase().contains(_search)) return false;
                  return true;
                }).toList();
                if (filtered.isEmpty) {
                  return const Center(child: Text('No exercises found.\nTry a different search.'));
                }
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(exercisesProvider.future),
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final ex = filtered[i];
                      return ListTile(
                        leading: CircleAvatar(child: Text(ex.name[0].toUpperCase())),
                        title: Text(ex.name),
                        subtitle: Text('${_cap(ex.muscleGroup)} · ${_cap(ex.exerciseType)}'),
                        trailing: ex.isCustom ? const Chip(label: Text('Custom')) : null,
                        onTap: () => context.go('/exercises/${ex.id}'),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showCreateDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final equipCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String muscle = 'chest';
    String type = 'barbell';
    bool saving = false;
    String? error;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Create Exercise', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 12),
                if (error != null) Text(error!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Exercise Name *')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: muscle,
                  decoration: const InputDecoration(labelText: 'Muscle Group'),
                  items: _muscles.map((m) => DropdownMenuItem(value: m, child: Text(_cap(m)))).toList(),
                  onChanged: (v) => setModalState(() => muscle = v!),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Equipment Type'),
                  items: ['barbell', 'dumbbell', 'machine', 'cable', 'bodyweight', 'cardio', 'other']
                      .map((t) => DropdownMenuItem(value: t, child: Text(_cap(t))))
                      .toList(),
                  onChanged: (v) => setModalState(() => type = v!),
                ),
                const SizedBox(height: 12),
                TextField(controller: equipCtrl, decoration: const InputDecoration(labelText: 'Equipment (optional)')),
                const SizedBox(height: 12),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description (optional)')),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty) {
                            setModalState(() => error = 'Name is required');
                            return;
                          }
                          setModalState(() { saving = true; error = null; });
                          try {
                            await ref.read(actionsProvider).createExercise(
                                  name: nameCtrl.text.trim(),
                                  muscleGroup: muscle,
                                  exerciseType: type,
                                  equipment: equipCtrl.text.trim().isEmpty ? null : equipCtrl.text.trim(),
                                  description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
                                );
                            if (ctx.mounted) Navigator.pop(ctx);
                          } on ApiException catch (e) {
                            setModalState(() { error = e.message; saving = false; });
                          }
                        },
                  child: saving
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Create'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ExerciseDetailScreen extends ConsumerWidget {
  final String exerciseId;
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).replaceAll('_', ' ');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercisesAsync = ref.watch(exercisesProvider);
    final progressAsync = ref.watch(exerciseProgressProvider(exerciseId));

    return Scaffold(
      appBar: AppBar(title: const Text('Exercise Detail')),
      body: exercisesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (exercises) {
          final ex = exercises.where((e) => e.id == exerciseId).firstOrNull;
          if (ex == null) return const Center(child: Text('Exercise not found'));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ex.name, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          Chip(label: Text(_cap(ex.muscleGroup)), avatar: const Icon(Icons.fitness_center, size: 16)),
                          Chip(label: Text(_cap(ex.exerciseType))),
                          if (ex.equipment != null) Chip(label: Text(ex.equipment!)),
                          if (ex.isCustom) Chip(label: const Text('Custom'), backgroundColor: Theme.of(context).colorScheme.secondaryContainer),
                        ],
                      ),
                      if (ex.description != null) ...[const SizedBox(height: 8), Text(ex.description!)],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              progressAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => _emptyProgress(),
                data: (progress) {
                  if (progress.history.isEmpty) return _emptyProgress();

                  final sessionMax = <String, double>{};
                  for (final h in progress.history) {
                    if (h.weightKg != null && h.weightKg! > (sessionMax[h.sessionId] ?? 0)) {
                      sessionMax[h.sessionId] = h.weightKg!;
                    }
                  }
                  final spots = sessionMax.values.toList().reversed.toList().asMap().entries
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
                            trailing: Text('${progress.bestWeightKg} kg',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      const SizedBox(height: 16),
                      if (spots.length > 1) ...[
                        Text('Weight Progress', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 180,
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
                        const SizedBox(height: 16),
                      ],
                      Text('Recent Sets', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      ...progress.history.take(10).map((h) => ListTile(
                            dense: true,
                            title: Text('${h.weightKg ?? "-"} kg × ${h.reps ?? "-"} reps'),
                            subtitle: Text('${h.sessionDate.day}/${h.sessionDate.month}/${h.sessionDate.year}'),
                            trailing: Icon(
                              h.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: h.isCompleted ? Colors.green : Colors.grey,
                            ),
                          )),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _emptyProgress() => const Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.bar_chart, size: 64),
            SizedBox(height: 16),
            Text('No progress data yet', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Complete a workout with this exercise to see progress.'),
          ],
        ),
      );
}
