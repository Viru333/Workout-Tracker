import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../core/models.dart';
import '../core/providers.dart';

class ActiveWorkoutScreen extends ConsumerWidget {
  const ActiveWorkoutScreen({super.key});

  String _fmt(Duration d) => d.inHours > 0
      ? '${d.inHours}h ${d.inMinutes % 60}m'
      : '${d.inMinutes % 60}m ${d.inSeconds % 60}s';

  Future<void> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Leave Workout?'),
        content: const Text('Your workout is saved and you can resume it later.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave')),
        ],
      ),
    );
    if (leave == true && context.mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(activeWorkoutProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Active Workout'),
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => _confirmLeave(context)),
          actions: [
            StreamBuilder(
              stream: Stream.periodic(const Duration(seconds: 1)),
              builder: (_, __) {
                final session = sessionAsync.valueOrNull;
                if (session == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Center(
                    child: Text(
                      _fmt(DateTime.now().difference(session.startedAt)),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        body: sessionAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (session) {
            if (session == null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('No active workout.'),
                    const SizedBox(height: 12),
                    ElevatedButton(onPressed: () => context.go('/routines'), child: const Text('Start Workout')),
                  ],
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              children: [
                Card(
                  child: ListTile(
                    title: Text(session.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    subtitle: Text('${session.workoutExercises.length} exercise(s)'),
                  ),
                ),
                const SizedBox(height: 8),
                ...session.workoutExercises.map((we) => _ExerciseCard(sessionId: session.id, we: we)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => _showAddExercise(context, session.id, session.workoutExercises.length),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Exercise'),
                ),
              ],
            );
          },
        ),
        bottomNavigationBar: sessionAsync.valueOrNull == null
            ? null
            : _BottomBar(session: sessionAsync.valueOrNull!),
      ),
    );
  }

  void _showAddExercise(BuildContext context, String sessionId, int nextOrder) {
    Exercise? selected;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final exercisesAsync = ref.watch(exercisesProvider);
          return StatefulBuilder(
            builder: (ctx, setState) => Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Add Exercise', style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  exercisesAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => Text('Error: $e'),
                    data: (list) => DropdownButtonFormField<Exercise>(
                      initialValue: selected,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Exercise'),
                      items: list.map((e) => DropdownMenuItem(value: e, child: Text(e.name, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) => setState(() => selected = v),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: saving || selected == null
                        ? null
                        : () async {
                            setState(() => saving = true);
                            try {
                              await ref.read(activeWorkoutProvider.notifier).addExercise(
                                    sessionId,
                                    selected!.id,
                                    orderIndex: nextOrder,
                                  );
                              if (ctx.mounted) Navigator.pop(ctx);
                            } finally {
                              if (ctx.mounted) setState(() => saving = false);
                            }
                          },
                    child: saving
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Add'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ExerciseCard extends ConsumerWidget {
  final String sessionId;
  final WorkoutExercise we;
  const _ExerciseCard({required this.sessionId, required this.we});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            title: Text(we.exerciseNameSnapshot, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(we.exercise.muscleGroup),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Remove Exercise?'),
                    content: Text('Remove ${we.exerciseNameSnapshot} and all its sets?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Remove', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
                if (ok == true) await ref.read(activeWorkoutProvider.notifier).removeExercise(sessionId, we.id);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                SizedBox(width: 32, child: Text('Set', style: TextStyle(color: cs.outline, fontSize: 12))),
                const SizedBox(width: 8),
                Expanded(child: Text('kg', style: TextStyle(color: cs.outline, fontSize: 12))),
                Expanded(child: Text('Reps', style: TextStyle(color: cs.outline, fontSize: 12))),
                SizedBox(width: 48, child: Text('Done', style: TextStyle(color: cs.outline, fontSize: 12))),
              ],
            ),
          ),
          ...we.sets.map((s) => InkWell(
                onTap: () => _showSetDialog(context, ref, existing: s),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  child: Row(
                    children: [
                      SizedBox(width: 32, child: Text('${s.setNumber}', style: const TextStyle(fontWeight: FontWeight.bold))),
                      const SizedBox(width: 8),
                      Expanded(child: Text(s.weightKg != null ? '${s.weightKg}' : '-')),
                      Expanded(child: Text(s.reps != null ? '${s.reps}' : '-')),
                      SizedBox(
                        width: 48,
                        child: Checkbox(
                          value: s.isCompleted,
                          onChanged: (v) => ref.read(activeWorkoutProvider.notifier).updateSet(
                                sessionId: sessionId,
                                weId: we.id,
                                setId: s.id,
                                isCompleted: v,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              )),
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextButton.icon(
              onPressed: () => _showSetDialog(context, ref),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Set'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSetDialog(BuildContext context, WidgetRef ref, {ExerciseSet? existing}) async {
    final defaultWeight = existing?.weightKg ?? (we.sets.isNotEmpty ? we.sets.last.weightKg : null);
    final defaultReps = existing?.reps ?? (we.sets.isNotEmpty ? we.sets.last.reps : null);
    final weightCtrl = TextEditingController(text: defaultWeight != null ? '$defaultWeight' : '');
    final repsCtrl = TextEditingController(text: defaultReps != null ? '$defaultReps' : '');
    bool saving = false;
    String? error;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Set ${existing?.setNumber ?? we.sets.length + 1}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
              TextField(
                controller: weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Weight (kg)', hintText: '0.0'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: repsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Reps', hintText: '0'),
              ),
            ],
          ),
          actions: [
            if (existing != null)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: saving
                    ? null
                    : () async {
                        setState(() => saving = true);
                        await ref.read(activeWorkoutProvider.notifier).deleteSet(sessionId, we.id, existing.id);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                child: const Text('Delete'),
              ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final w = double.tryParse(weightCtrl.text);
                      final r = int.tryParse(repsCtrl.text);
                      if (weightCtrl.text.isNotEmpty && w == null) {
                        setState(() => error = 'Invalid weight value');
                        return;
                      }
                      if (repsCtrl.text.isNotEmpty && r == null) {
                        setState(() => error = 'Invalid reps value');
                        return;
                      }
                      setState(() { saving = true; error = null; });
                      try {
                        final notifier = ref.read(activeWorkoutProvider.notifier);
                        if (existing == null) {
                          await notifier.addSet(
                            sessionId: sessionId,
                            weId: we.id,
                            setNumber: we.sets.length + 1,
                            weightKg: w,
                            reps: r,
                            isCompleted: true,
                          );
                        } else {
                          await notifier.updateSet(
                            sessionId: sessionId,
                            weId: we.id,
                            setId: existing.id,
                            weightKg: w,
                            reps: r,
                          );
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                      } on ApiException catch (e) {
                        setState(() { error = e.message; saving = false; });
                      }
                    },
              child: saving
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends ConsumerWidget {
  final WorkoutSession session;
  const _BottomBar({required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: cs.error, side: BorderSide(color: cs.error)),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Discard Workout?'),
                    content: const Text('This will permanently delete this workout and all recorded sets.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Discard'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(activeWorkoutProvider.notifier).discardWorkout(session.id);
                  if (context.mounted) context.go('/home');
                }
              },
              child: const Text('Discard'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: cs.primary, foregroundColor: cs.onPrimary),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Finish Workout?'),
                    content: const Text('Complete this workout and save it to history?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep Going')),
                      ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Finish')),
                    ],
                  ),
                );
                if (ok == true) {
                  try {
                    final completed = await ref.read(activeWorkoutProvider.notifier).finishWorkout(session.id);
                    if (context.mounted) context.go('/workout/complete', extra: completed);
                  } on ApiException catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
                    }
                  }
                }
              },
              child: const Text('Finish Workout'),
            ),
          ),
        ],
      ),
    );
  }
}

class WorkoutCompleteScreen extends StatelessWidget {
  final WorkoutSession? session;
  const WorkoutCompleteScreen({super.key, this.session});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = session;
    final dur = s?.duration ?? Duration.zero;
    final durText = dur.inHours > 0 ? '${dur.inHours}h ${dur.inMinutes % 60}m' : '${dur.inMinutes % 60}m';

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
                Text('Workout Complete!', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (s != null) ...[
                  Text(s.displayName, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 20),
                  _row(context, Icons.timer_outlined, 'Duration', durText),
                  _row(context, Icons.fitness_center, 'Exercises', '${s.workoutExercises.length}'),
                  _row(
                    context,
                    Icons.format_list_numbered,
                    'Total Sets',
                    '${s.workoutExercises.fold<int>(0, (sum, we) => sum + we.sets.length)}',
                  ),
                ],
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () => context.go('/history'),
                  style: ElevatedButton.styleFrom(backgroundColor: cs.primary, foregroundColor: cs.onPrimary, minimumSize: const Size(double.infinity, 48)),
                  child: const Text('View History'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => context.go('/home'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                  child: const Text('Go Home'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Text(label, style: Theme.of(context).textTheme.bodyLarge),
            const Spacer(),
            Text(value, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
      );
}
