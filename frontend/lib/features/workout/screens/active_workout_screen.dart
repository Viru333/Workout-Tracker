import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_tracker/core/providers/providers.dart';
import 'package:gym_tracker/core/models/models.dart';
import 'package:gym_tracker/core/api/api_client.dart';

class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  ConsumerState<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  late DateTime _startTime;

  @override
  void initState() {
    super.initState();
    _startTime = DateTime.now();
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m ${s}s';
  }

  @override
  Widget build(BuildContext context) {
    final sessionAsync = ref.watch(activeWorkoutProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) {
          final leave = await showDialog<bool>(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Leave Workout?'),
              content: const Text('Your workout is saved and you can resume it later.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Stay')),
                TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Leave')),
              ],
            ),
          );
          if (leave == true && context.mounted) context.go('/home');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Active Workout'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              final leave = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Leave Workout?'),
                  content: const Text('Your workout is saved and you can resume it later.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Stay')),
                    TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Leave')),
                  ],
                ),
              );
              if (leave == true && context.mounted) context.go('/home');
            },
          ),
          actions: [
            StreamBuilder(
              stream: Stream.periodic(const Duration(seconds: 1)),
              builder: (context, _) {
                final session = sessionAsync.value;
                final start = session?.startedAt ?? _startTime;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Center(
                    child: Text(
                      _formatDuration(DateTime.now().difference(start)),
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
                    ElevatedButton(
                      onPressed: () => context.go('/routines'),
                      child: const Text('Start Workout'),
                    ),
                  ],
                ),
              );
            }
            return _WorkoutBody(session: session);
          },
        ),
        bottomNavigationBar: sessionAsync.value != null
            ? _WorkoutBottomBar(session: sessionAsync.value!)
            : null,
      ),
    );
  }
}

class _WorkoutBody extends ConsumerWidget {
  final WorkoutSession session;
  const _WorkoutBody({required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Header
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(session.displayName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 4),
                Text('${session.workoutExercises.length} exercise(s)',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Exercises
        ...session.workoutExercises.map((we) => _WorkoutExerciseCard(
              workoutExercise: we,
              sessionId: session.id,
            )),
        const SizedBox(height: 8),
        // Add exercise button
        OutlinedButton.icon(
          onPressed: () => _addExercise(context, ref, session.id),
          icon: const Icon(Icons.add),
          label: const Text('Add Exercise'),
        ),
        const SizedBox(height: 80), // Space for bottom bar
      ],
    );
  }

  void _addExercise(BuildContext context, WidgetRef ref, String sessionId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddExerciseToWorkoutSheet(
        sessionId: sessionId,
        currentCount: session.workoutExercises.length,
      ),
    );
  }
}

class _WorkoutExerciseCard extends ConsumerWidget {
  final WorkoutExercise workoutExercise;
  final String sessionId;
  const _WorkoutExerciseCard({required this.workoutExercise, required this.sessionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final we = workoutExercise;
    final cs = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            title: Text(we.exerciseNameSnapshot,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(we.exercise.muscleGroup),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _removeExercise(context, ref),
            ),
          ),
          // Set rows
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
          ...we.sets.map((s) => _SetRow(
                exerciseSet: s,
                sessionId: sessionId,
                weId: we.id,
              )),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextButton.icon(
              onPressed: () => _addSet(context, ref),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Set'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addSet(BuildContext context, WidgetRef ref) async {
    // Find previous set values as defaults
    double? lastWeight = we.sets.isNotEmpty ? we.sets.last.weightKg : null;
    int? lastReps = we.sets.isNotEmpty ? we.sets.last.reps : null;

    await showDialog(
      context: context,
      builder: (_) => _AddSetDialog(
        setNumber: we.sets.length + 1,
        defaultWeight: lastWeight,
        defaultReps: lastReps,
        onSave: (weight, reps) async {
          await ref.read(activeWorkoutProvider.notifier).addSet(
                sessionId: sessionId,
                weId: we.id,
                setNumber: we.sets.length + 1,
                weightKg: weight,
                reps: reps,
                isCompleted: true,
              );
        },
      ),
    );
  }

  WorkoutExercise get we => workoutExercise;

  Future<void> _removeExercise(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Exercise?'),
        content: Text('Remove ${we.exerciseNameSnapshot} and all its sets?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(activeWorkoutProvider.notifier).removeExercise(sessionId, we.id);
    }
  }
}

class _SetRow extends ConsumerWidget {
  final ExerciseSet exerciseSet;
  final String sessionId;
  final String weId;
  const _SetRow({required this.exerciseSet, required this.sessionId, required this.weId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = exerciseSet;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text('${s.setNumber}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(s.weightKg != null ? '${s.weightKg}' : '-'),
          ),
          Expanded(
            child: Text(s.reps != null ? '${s.reps}' : '-'),
          ),
          SizedBox(
            width: 48,
            child: Row(
              children: [
                Checkbox(
                  value: s.isCompleted,
                  onChanged: (v) => ref.read(activeWorkoutProvider.notifier).updateSet(
                        sessionId: sessionId,
                        weId: weId,
                        setId: s.id,
                        isCompleted: v,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddSetDialog extends StatefulWidget {
  final int setNumber;
  final double? defaultWeight;
  final int? defaultReps;
  final Future<void> Function(double?, int?) onSave;

  const _AddSetDialog({
    required this.setNumber,
    this.defaultWeight,
    this.defaultReps,
    required this.onSave,
  });

  @override
  State<_AddSetDialog> createState() => _AddSetDialogState();
}

class _AddSetDialogState extends State<_AddSetDialog> {
  late TextEditingController _weightCtrl;
  late TextEditingController _repsCtrl;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _weightCtrl = TextEditingController(
        text: widget.defaultWeight != null ? '${widget.defaultWeight}' : '');
    _repsCtrl = TextEditingController(
        text: widget.defaultReps != null ? '${widget.defaultReps}' : '');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Set ${widget.setNumber}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red)),
          TextField(
            controller: _weightCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Weight (kg)',
              hintText: '0.0',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _repsCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Reps',
              hintText: '0',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _loading ? null : _save,
          child: _loading
              ? const SizedBox(
                  height: 16, width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final weight = double.tryParse(_weightCtrl.text);
    final reps = int.tryParse(_repsCtrl.text);
    if (_weightCtrl.text.isNotEmpty && weight == null) {
      setState(() => _error = 'Invalid weight value');
      return;
    }
    if (_repsCtrl.text.isNotEmpty && reps == null) {
      setState(() => _error = 'Invalid reps value');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await widget.onSave(weight, reps);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      setState(() { _error = e.message; _loading = false; });
    }
  }
}

class _AddExerciseToWorkoutSheet extends ConsumerStatefulWidget {
  final String sessionId;
  final int currentCount;
  const _AddExerciseToWorkoutSheet({required this.sessionId, required this.currentCount});

  @override
  ConsumerState<_AddExerciseToWorkoutSheet> createState() =>
      _AddExerciseToWorkoutSheetState();
}

class _AddExerciseToWorkoutSheetState extends ConsumerState<_AddExerciseToWorkoutSheet> {
  Exercise? _selected;
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final exercisesAsync = ref.watch(exercisesProvider(null));
    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add Exercise', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          exercisesAsync.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
            data: (exercises) => DropdownButtonFormField<Exercise>(
              initialValue: _selected,
              decoration: const InputDecoration(labelText: 'Exercise'),
              isExpanded: true,
              items: exercises
                  .map((e) => DropdownMenuItem(value: e, child: Text(e.name, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (v) => setState(() => _selected = v),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loading || _selected == null ? null : _add,
            child: _loading
                ? const SizedBox(
                    height: 20, width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _add() async {
    if (_selected == null) return;
    setState(() => _loading = true);
    try {
      await ref.read(activeWorkoutProvider.notifier).addExercise(
            widget.sessionId, _selected!.id);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}

class _WorkoutBottomBar extends ConsumerWidget {
  final WorkoutSession session;
  const _WorkoutBottomBar({required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: cs.error,
                side: BorderSide(color: cs.error),
              ),
              onPressed: () => _discard(context, ref),
              child: const Text('Discard'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
              ),
              onPressed: () => _finish(context, ref),
              child: const Text('Finish Workout'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Finish Workout?'),
        content: const Text('Complete this workout and save it to history?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep Going')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Finish')),
        ],
      ),
    );
    if (confirm == true) {
      try {
        final completedSession = await ref
            .read(activeWorkoutProvider.notifier)
            .finishWorkout(session.id);
        if (context.mounted) {
          context.go('/workout/complete', extra: completedSession);
        }
      } on ApiException catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message)),
          );
        }
      }
    }
  }

  Future<void> _discard(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Discard Workout?'),
        content: const Text(
            'This will permanently delete this workout and all recorded sets. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Discard')),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(activeWorkoutProvider.notifier).discardWorkout(session.id);
      if (context.mounted) context.go('/home');
    }
  }
}
