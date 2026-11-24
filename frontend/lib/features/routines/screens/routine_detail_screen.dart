import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gym_tracker/core/providers/providers.dart';
import 'package:gym_tracker/core/models/models.dart';

final _routineDetailProvider = FutureProvider.family<Routine, String>((ref, id) async {
  return ref.watch(apiClientProvider).getRoutine(id);
});

class RoutineDetailScreen extends ConsumerWidget {
  final String routineId;
  const RoutineDetailScreen({super.key, required this.routineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routineAsync = ref.watch(_routineDetailProvider(routineId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Routine'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _addExercise(context, ref),
            tooltip: 'Add Exercise',
          ),
        ],
      ),
      body: routineAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (routine) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(routine.name,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            if (routine.description != null)
              Text(routine.description!,
                  style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (routine.routineExercises.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('No exercises yet. Tap + to add exercises.'),
                ),
              )
            else
              ...routine.routineExercises.map((re) => Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Text('${re.orderIndex + 1}'),
                      ),
                      title: Text(re.exercise.name),
                      subtitle: Text(
                          '${re.plannedSets} sets${re.targetReps != null ? " × ${re.targetReps} reps" : ""}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () => _removeExercise(context, ref, re.id),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Future<void> _addExercise(BuildContext context, WidgetRef ref) async {
    final routine = ref.read(_routineDetailProvider(routineId)).value;
    if (routine == null) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddExerciseSheet(
        routineId: routineId,
        currentCount: routine.routineExercises.length,
        onAdded: () => ref.invalidate(_routineDetailProvider(routineId)),
      ),
    );
  }

  Future<void> _removeExercise(
      BuildContext context, WidgetRef ref, String reId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove Exercise?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(apiClientProvider).removeExerciseFromRoutine(routineId, reId);
      ref.invalidate(_routineDetailProvider(routineId));
    }
  }
}

class _AddExerciseSheet extends ConsumerStatefulWidget {
  final String routineId;
  final int currentCount;
  final VoidCallback onAdded;
  const _AddExerciseSheet({
    required this.routineId,
    required this.currentCount,
    required this.onAdded,
  });

  @override
  ConsumerState<_AddExerciseSheet> createState() => _AddExerciseSheetState();
}

class _AddExerciseSheetState extends ConsumerState<_AddExerciseSheet> {
  Exercise? _selected;
  int _sets = 3;
  int? _reps;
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
              items: exercises
                  .map((e) => DropdownMenuItem(value: e, child: Text(e.name)))
                  .toList(),
              onChanged: (v) => setState(() => _selected = v),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: '$_sets',
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Sets'),
                  onChanged: (v) => _sets = int.tryParse(v) ?? 3,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Reps (opt.)'),
                  onChanged: (v) => _reps = int.tryParse(v),
                ),
              ),
            ],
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
      await ref.read(apiClientProvider).addExerciseToRoutine(
        routineId: widget.routineId,
        exerciseId: _selected!.id,
        orderIndex: widget.currentCount,
        plannedSets: _sets,
        targetReps: _reps,
      );
      widget.onAdded();
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
