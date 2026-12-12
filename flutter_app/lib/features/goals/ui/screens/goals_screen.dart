import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/goal/goal_model.dart';

import '../../../tasks/logic/tasks_cubit.dart';
import '../../../tasks/logic/tasks_state.dart';

import '../../../tasks/ui/screens/task_editor_screen.dart';

import '../widgets/goal_card.dart';
import 'goal_editor_screen.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  Future<void> _openEditor(BuildContext context, [GoalModel? goal]) async {
    final cubit = context.read<TasksCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: GoalEditorScreen(goal: goal),
        ),
      ),
    );
  }

  Future<void> _addTask(BuildContext context, String goalId) async {
    final cubit = context.read<TasksCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: TaskEditorScreen(initialGoalId: goalId),
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, GoalModel goal) async {
    final cubit = context.read<TasksCubit>();

    if (cubit.state.tasksForGoal(goal.id).isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Remove or reassign linked tasks first.')),
      );

      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete goal?'),
        content: Text('Delete "${goal.title}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && !cubit.isClosed) {
      await cubit.deleteGoal(goal.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final cubit = context.read<TasksCubit>();

    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        final busy = state.isLoading || state.isSaving || !state.isReady;

        final activeGoals = state.goals.where((item) => item.isActive).length;

        final completedGoals = state.goals
            .where((item) => item.isCompleted)
            .length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('My Goals'),
            actions: [
              IconButton(
                onPressed: state.isLoading || state.isSaving
                    ? null
                    : cubit.initialize,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),

          floatingActionButton: FloatingActionButton.extended(
            onPressed: busy ? null : () => _openEditor(context),
            icon: const Icon(Icons.add),
            label: const Text('Goal'),
          ),

          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: cubit.initialize,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
                children: [
                  Text('Your direction', style: theme.textTheme.headlineMedium),

                  const SizedBox(height: 8),

                  const Text('Small actions. Meaningful progress.'),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Text(
                                  '$activeGoals',
                                  style: theme.textTheme.headlineMedium,
                                ),
                                const Text('Active goals'),
                              ],
                            ),
                          ),
                        ),
                      ),

                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Text(
                                  '$completedGoals',
                                  style: theme.textTheme.headlineMedium,
                                ),
                                const Text('Completed'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  if (state.isLoading || state.isSaving)
                    const LinearProgressIndicator(),

                  if (state.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(state.errorMessage!),
                    ),

                  if (state.goals.isEmpty && state.isReady && !state.isLoading)
                    const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: Text('Create your first goal.')),
                    ),

                  ...state.goals.map((goal) {
                    final tasks = state
                        .tasksForGoal(goal.id)
                        .where((item) => !item.isCancelled)
                        .toList();

                    final completed = tasks
                        .where((item) => item.isCompleted)
                        .length;

                    return GoalCard(
                      goal: goal,
                      progress: state.goalProgress(goal.id),
                      completedTasks: completed,
                      totalTasks: tasks.length,
                      isBusy: busy,
                      onEdit: () {
                        _openEditor(context, goal);
                      },
                      onAddTask: () {
                        _addTask(context, goal.id);
                      },
                      onDelete: () {
                        _delete(context, goal);
                      },
                      onStatusChanged: (status) {
                        cubit.setGoalStatus(goal.id, status);
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
