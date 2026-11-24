import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_tracker/core/providers/providers.dart';
import 'package:gym_tracker/core/models/models.dart';
import 'package:gym_tracker/core/api/api_client.dart';

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routinesAsync = ref.watch(routinesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Routines'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showCreateDialog(context, ref),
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
              TextButton(
                onPressed: () => ref.refresh(routinesProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (routines) {
          if (routines.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.list_alt, size: 64),
                  const SizedBox(height: 16),
                  const Text('No routines yet',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () => _showCreateDialog(context, ref),
                    icon: const Icon(Icons.add),
                    label: const Text('Create Routine'),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            itemCount: routines.length,
            padding: const EdgeInsets.all(12),
            itemBuilder: (context, i) => _RoutineCard(
              routine: routines[i],
              onDeleted: () => ref.refresh(routinesProvider),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _startEmptyWorkout(context, ref),
        icon: const Icon(Icons.play_arrow),
        label: const Text('Empty Workout'),
      ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CreateRoutineSheet(
          onCreated: () => ref.refresh(routinesProvider)),
    );
  }

  Future<void> _startEmptyWorkout(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(activeWorkoutProvider.notifier).startEmpty();
      if (context.mounted) context.go('/workout/active');
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }
}

class _RoutineCard extends ConsumerWidget {
  final Routine routine;
  final VoidCallback onDeleted;
  const _RoutineCard({required this.routine, required this.onDeleted});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: ListTile(
        title: Text(routine.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('${routine.routineExercises.length} exercise(s)'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.go('/routines/${routine.id}'),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, ref),
            ),
            IconButton(
              icon: const Icon(Icons.play_arrow),
              color: Theme.of(context).colorScheme.primary,
              onPressed: () => _startFromRoutine(context, ref),
            ),
          ],
        ),
        onTap: () => context.go('/routines/${routine.id}'),
      ),
    );
  }

  Future<void> _startFromRoutine(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(activeWorkoutProvider.notifier).startFromRoutine(routine.id);
      if (context.mounted) context.go('/workout/active');
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Routine?'),
        content: Text('Delete "${routine.name}"? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      await ref.read(apiClientProvider).deleteRoutine(routine.id);
      onDeleted();
    }
  }
}

class _CreateRoutineSheet extends ConsumerStatefulWidget {
  final VoidCallback onCreated;
  const _CreateRoutineSheet({required this.onCreated});

  @override
  ConsumerState<_CreateRoutineSheet> createState() => _CreateRoutineSheetState();
}

class _CreateRoutineSheetState extends ConsumerState<_CreateRoutineSheet> {
  final _nameController = TextEditingController();
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Create Routine', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Routine Name *'),
            autofocus: true,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loading ? null : _create,
            child: _loading
                ? const SizedBox(
                    height: 20, width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _create() async {
    if (_nameController.text.trim().isEmpty) return;
    setState(() => _loading = true);
    try {
      await ref.read(apiClientProvider).createRoutine(name: _nameController.text.trim());
      widget.onCreated();
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
