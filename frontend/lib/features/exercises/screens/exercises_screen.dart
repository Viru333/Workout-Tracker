import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_tracker/core/providers/providers.dart';
import 'package:gym_tracker/core/api/api_client.dart';

final _searchProvider = StateProvider<String>((ref) => '');
final _muscleFilterProvider = StateProvider<String?>((ref) => null);

class ExercisesScreen extends ConsumerWidget {
  const ExercisesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watch(_searchProvider);
    final muscleFilter = ref.watch(_muscleFilterProvider);
    final exercisesAsync = ref.watch(exercisesProvider(search));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exercise Library'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showCreateExerciseDialog(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search exercises...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => ref.read(_searchProvider.notifier).state = v,
            ),
          ),
          _MuscleGroupFilter(),
          Expanded(
            child: exercisesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (exercises) {
                final filtered = muscleFilter == null
                    ? exercises
                    : exercises.where((e) => e.muscleGroup == muscleFilter).toList();
                if (filtered.isEmpty) {
                  return const Center(
                    child: Text('No exercises found.\nTry a different search.'),
                  );
                }
                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, i) {
                    final ex = filtered[i];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(ex.name[0].toUpperCase()),
                      ),
                      title: Text(ex.name),
                      subtitle: Text(
                          '${_capitalize(ex.muscleGroup)} · ${_capitalize(ex.exerciseType)}'),
                      trailing: ex.isCustom
                          ? const Chip(label: Text('Custom'))
                          : null,
                      onTap: () => context.go('/exercises/${ex.id}'),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1).replaceAll('_', ' ');

  void _showCreateExerciseDialog(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CreateExerciseSheet(onCreated: () {
        ref.invalidate(exercisesProvider);
      }),
    );
  }
}

class _MuscleGroupFilter extends ConsumerWidget {
  final List<String> muscles = const [
    'chest', 'back', 'shoulders', 'biceps', 'triceps',
    'quadriceps', 'hamstrings', 'glutes', 'calves', 'core',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_muscleFilterProvider);
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: const Text('All'),
              selected: selected == null,
              onSelected: (_) =>
                  ref.read(_muscleFilterProvider.notifier).state = null,
            ),
          ),
          ...muscles.map((m) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(_cap(m)),
                  selected: selected == m,
                  onSelected: (_) =>
                      ref.read(_muscleFilterProvider.notifier).state =
                          selected == m ? null : m,
                ),
              )),
        ],
      ),
    );
  }

  String _cap(String s) => s[0].toUpperCase() + s.substring(1);
}

class _CreateExerciseSheet extends ConsumerStatefulWidget {
  final VoidCallback onCreated;
  const _CreateExerciseSheet({required this.onCreated});

  @override
  ConsumerState<_CreateExerciseSheet> createState() =>
      _CreateExerciseSheetState();
}

class _CreateExerciseSheetState extends ConsumerState<_CreateExerciseSheet> {
  final _nameController = TextEditingController();
  final _equipmentController = TextEditingController();
  final _descController = TextEditingController();
  String _muscleGroup = 'chest';
  String _exerciseType = 'barbell';
  bool _loading = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Create Exercise',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          if (_error != null)
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(labelText: 'Exercise Name *'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _muscleGroup,
            decoration: const InputDecoration(labelText: 'Muscle Group'),
            items: ['chest', 'back', 'shoulders', 'biceps', 'triceps',
                    'quadriceps', 'hamstrings', 'glutes', 'calves', 'core']
                .map((m) => DropdownMenuItem(
                    value: m,
                    child: Text(m[0].toUpperCase() + m.substring(1))))
                .toList(),
            onChanged: (v) => setState(() => _muscleGroup = v!),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _exerciseType,
            decoration: const InputDecoration(labelText: 'Equipment Type'),
            items: ['barbell', 'dumbbell', 'machine', 'cable', 'bodyweight', 'cardio', 'other']
                .map((t) => DropdownMenuItem(
                    value: t,
                    child: Text(t[0].toUpperCase() + t.substring(1))))
                .toList(),
            onChanged: (v) => setState(() => _exerciseType = v!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _equipmentController,
            decoration: const InputDecoration(labelText: 'Equipment (optional)'),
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
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Name is required');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final api = ref.read(apiClientProvider);
      await api.createExercise(
        name: _nameController.text.trim(),
        muscleGroup: _muscleGroup,
        exerciseType: _exerciseType,
        equipment: _equipmentController.text.trim().isEmpty
            ? null
            : _equipmentController.text.trim(),
        description: _descController.text.trim().isEmpty
            ? null
            : _descController.text.trim(),
      );
      widget.onCreated();
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      setState(() { _error = e.message; _loading = false; });
    }
  }
}
