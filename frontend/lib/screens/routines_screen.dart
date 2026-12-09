import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../core/models.dart';
import '../core/providers.dart';

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routinesAsync = ref.watch(routinesProvider);
    final activeSession = ref.watch(activeWorkoutProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout & Routines'),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_book_outlined),
            tooltip: 'Exercise Library',
            onPressed: () => context.go('/exercises'),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Create Routine',
            onPressed: () => _showCreateRoutine(context, ref),
          ),
        ],
      ),
      body: routinesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Error: $e'),
              TextButton(onPressed: () => ref.invalidate(routinesProvider), child: const Text('Retry')),
            ],
          ),
        ),
        data: (routines) => RefreshIndicator(
          onRefresh: () => ref.refresh(routinesProvider.future),
          child: routines.isEmpty
              ? ListView(
                  children: [
                    if (activeSession != null) _activeBanner(context, activeSession),
                    const SizedBox(height: 100),
                    const Icon(Icons.list_alt, size: 64),
                    const SizedBox(height: 16),
                    const Center(child: Text('No routines yet', style: TextStyle(fontWeight: FontWeight.bold))),
                    const SizedBox(height: 12),
                    Center(
                      child: ElevatedButton.icon(
                        onPressed: () => _showCreateRoutine(context, ref),
                        icon: const Icon(Icons.add),
                        label: const Text('Create Routine'),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                  itemCount: routines.length + (activeSession != null ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (activeSession != null && i == 0) {
                      return _activeBanner(context, activeSession);
                    }
                    final r = routines[activeSession != null ? i - 1 : i];
                    return Card(
                      child: ListTile(
                        title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${r.routineExercises.length} exercise(s)'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmDelete(context, ref, r),
                            ),
                            IconButton(
                              icon: const Icon(Icons.play_arrow),
                              color: Theme.of(context).colorScheme.primary,
                              onPressed: () => _startWorkout(context, ref, routineId: r.id),
                            ),
                          ],
                        ),
                        onTap: () => context.go('/routines/${r.id}'),
                      ),
                    );
                  },
                ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => activeSession != null
            ? context.go('/workout/active')
            : _startWorkout(context, ref),
        icon: const Icon(Icons.play_arrow),
        label: Text(activeSession != null ? 'Resume Workout' : 'Empty Workout'),
      ),
    );
  }

  Widget _activeBanner(BuildContext context, WorkoutSession active) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.primaryContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(Icons.play_circle_filled, color: cs.primary),
        title: const Text('Workout in progress', style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(active.displayName),
        trailing: TextButton(onPressed: () => context.go('/workout/active'), child: const Text('Resume')),
      ),
    );
  }

  Future<void> _startWorkout(BuildContext context, WidgetRef ref, {String? routineId}) async {
    try {
      final notifier = ref.read(activeWorkoutProvider.notifier);
      if (routineId != null) {
        await notifier.startFromRoutine(routineId);
      } else {
        await notifier.startEmpty();
      }
      if (context.mounted) context.go('/workout/active');
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Routine r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Routine?'),
        content: Text('Delete "${r.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(actionsProvider).deleteRoutine(r.id);
  }

  void _showCreateRoutine(BuildContext context, WidgetRef ref) {
    final ctrl = TextEditingController();
    bool saving = false;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Create Routine', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Routine Name *'), autofocus: true),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (ctrl.text.trim().isEmpty) return;
                        setState(() => saving = true);
                        try {
                          await ref.read(actionsProvider).createRoutine(name: ctrl.text.trim());
                          if (ctx.mounted) Navigator.pop(ctx);
                        } finally {
                          if (ctx.mounted) setState(() => saving = false);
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
    );
  }
}

class RoutineDetailScreen extends ConsumerWidget {
  final String routineId;
  const RoutineDetailScreen({super.key, required this.routineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routineAsync = ref.watch(routineDetailProvider(routineId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Routine'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Exercise',
            onPressed: () {
              final r = routineAsync.valueOrNull;
              if (r != null) _showAddExercise(context, ref, r.routineExercises.length);
            },
          ),
        ],
      ),
      body: routineAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (routine) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(routine.name, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            if (routine.description != null) Text(routine.description!),
            const SizedBox(height: 16),
            if (routine.routineExercises.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No exercises yet. Tap + to add exercises.')),
              )
            else
              ...routine.routineExercises.map((re) => Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Text('${re.orderIndex + 1}')),
                      title: Text(re.exercise.name),
                      subtitle: Text('${re.plannedSets} sets${re.targetReps != null ? " × ${re.targetReps} reps" : ""}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Remove Exercise?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
                              ],
                            ),
                          );
                          if (ok == true) {
                            await ref.read(actionsProvider).removeExerciseFromRoutine(routineId, re.id);
                          }
                        },
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  void _showAddExercise(BuildContext context, WidgetRef ref, int currentCount) {
    Exercise? selected;
    int sets = 3;
    int? reps;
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: '$sets',
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Sets'),
                          onChanged: (v) => sets = int.tryParse(v) ?? 3,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Reps (opt.)'),
                          onChanged: (v) => reps = int.tryParse(v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: saving || selected == null
                        ? null
                        : () async {
                            setState(() => saving = true);
                            try {
                              await ref.read(actionsProvider).addExerciseToRoutine(
                                    routineId: routineId,
                                    exerciseId: selected!.id,
                                    orderIndex: currentCount,
                                    plannedSets: sets,
                                    targetReps: reps,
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
