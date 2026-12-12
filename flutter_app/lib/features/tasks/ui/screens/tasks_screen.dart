import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/data/models/task/task_model.dart';
import '../../../../core/data/models/focus/focus_launch_arguments.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/buttons/app_icon_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/cards/progress_card.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/layout/app_header.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/feedback/app_dialog.dart';
import '../../../../core/widgets/states/empty_state_widget.dart';

import '../../logic/tasks_cubit.dart';
import '../../logic/tasks_state.dart';

import '../widgets/task_card.dart';
import 'task_editor_screen.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  Future<void> _openEditor(BuildContext context, [TaskModel? task]) async {
    final cubit = context.read<TasksCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: TaskEditorScreen(task: task),
        ),
      ),
    );
  }

  Future<void> _openGoals(BuildContext context) async {
    await context.push(AppRoutes.goals);

    if (!context.mounted) return;

    await context.read<TasksCubit>().initialize();
  }

  Future<void> _startFocus(BuildContext context, TaskModel task) async {
    await context.push(
      AppRoutes.startFocus,

      extra: FocusLaunchArguments(
        title: task.title,
        activityId: task.activityId,
        taskId: task.id,
        durationSeconds: task.estimatedDurationSeconds,
      ),
    );

    if (!context.mounted) return;

    await context.read<TasksCubit>().initialize();
  }

  Future<void> _delete(BuildContext context, TaskModel task) async {
    final cubit = context.read<TasksCubit>();

    final confirmed = await AppDialog.confirm(
      context,
      title: 'Delete task?',
      message: 'Delete "${task.title}" permanently?',
      confirmText: context.l10n.delete,
      cancelText: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed && !cubit.isClosed) {
      await cubit.deleteTask(task.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TasksCubit>();

    const filters = {
      'all': 'All',
      'pending': 'Pending',
      'in_progress': 'In progress',
      'completed': 'Completed',
      'overdue': 'Overdue',
      'cancelled': 'Cancelled',
    };

    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        final busy = state.isLoading || state.isSaving || !state.isReady;

        return AppScaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: busy ? null : () => _openEditor(context),
            icon: const Icon(Icons.add),
            label: const Text('Task'),
          ),

          body: RefreshIndicator(
            onRefresh: cubit.initialize,

            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.only(bottom: 100),

              children: [
                AppHeader(
                  title: context.l10n.tasks,
                  subtitle: 'Turn your time into meaningful progress.',

                  trailing: AppIconButton(
                    icon: Icons.flag_outlined,
                    tooltip: context.l10n.goals,

                    onPressed: busy ? null : () => _openGoals(context),
                  ),
                ),

                AppSpacing.vertical24,

                ProgressCard(
                  title: 'Task Progress',
                  progress: state.progress,

                  subtitle:
                      '${state.completedCount} completed'
                      ' · ${state.pendingCount} remaining'
                      ' · ${state.overdueCount} overdue',
                ),

                AppSpacing.vertical16,

                SecondaryButton(
                  text: '${context.l10n.goals} (${state.goals.length})',
                  icon: Icons.flag_outlined,

                  onPressed: busy ? null : () => _openGoals(context),
                ),

                AppSpacing.vertical24,

                AppSearchField(
                  hint: context.l10n.search,
                  onSearch: cubit.search,
                ),

                AppSpacing.vertical16,

                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,

                  child: Row(
                    children: filters.entries.map((item) {
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),

                        child: ChoiceChip(
                          label: Text(item.value),
                          selected: state.filter == item.key,

                          onSelected: busy
                              ? null
                              : (_) {
                                  cubit.setFilter(item.key);
                                },
                        ),
                      );
                    }).toList(),
                  ),
                ),

                AppSpacing.vertical24,

                if (state.isLoading || state.isSaving)
                  const LinearProgressIndicator(),

                if (state.errorMessage != null) ...[
                  AppCard(
                    child: ListTile(
                      title: Text(state.errorMessage!),

                      trailing: IconButton(
                        onPressed: state.isLoading || state.isSaving
                            ? null
                            : cubit.initialize,

                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                  ),

                  AppSpacing.vertical16,
                ],

                if (state.filteredTasks.isEmpty &&
                    state.isReady &&
                    !state.isLoading)
                  EmptyStateWidget(
                    title: 'No tasks found',
                    description: 'Create your next meaningful task.',
                    icon: Icons.task_alt,
                    actionText: 'Create Task',

                    onAction: busy ? null : () => _openEditor(context),
                  ),

                ...state.filteredTasks.map(
                  (task) => TaskCard(
                    task: task,
                    isBusy: busy,

                    activityName: state.activityName(task.activityId),

                    goalName: state.goalName(task.goalId),

                    onToggle: () {
                      cubit.toggleTaskCompleted(task);
                    },

                    onEdit: () {
                      _openEditor(context, task);
                    },

                    onDelete: () {
                      _delete(context, task);
                    },

                    onStatusChanged: (status) {
                      cubit.setTaskStatus(task.id, status);
                    },

                    onStartFocus: () {
                      _startFocus(context, task);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
