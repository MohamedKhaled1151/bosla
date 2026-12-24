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

  // ==================================================
  // Goal Editor
  // ==================================================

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

  // ==================================================
  // Add Linked Task
  // ==================================================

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

  // ==================================================
  // Delete Goal
  // ==================================================

  Future<void> _delete(BuildContext context, GoalModel goal) async {
    final cubit = context.read<TasksCubit>();

    if (cubit.isClosed ||
        cubit.state.isSaving ||
        cubit.state.isLoading ||
        !cubit.state.isReady) {
      return;
    }

    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final linkedTasks = cubit.state.tasksForGoal(goal.id);

    final taskCount = linkedTasks.length;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,

          icon: Icon(
            Icons.delete_outline_rounded,
            size: 40,
            color: colors.error,
          ),

          title: Text(isArabic ? 'حذف الهدف؟' : 'Delete goal?'),

          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                goal.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),

              const SizedBox(height: 16),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.errorContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.task_alt_rounded,
                      color: colors.onErrorContainer,
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Text(
                        isArabic
                            ? 'المهام المرتبطة حسب آخر تحميل: $taskCount'
                            : 'Linked tasks at last load: $taskCount',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Text(
                isArabic
                    ? 'سيتم حذف الهدف وجميع المهام المرتبطة به، '
                          'بما فيها المهام المكتملة والملغاة.'
                    : 'This goal and all linked tasks, including '
                          'completed and cancelled tasks, will be deleted.',
                style: theme.textTheme.bodyMedium,
              ),

              const SizedBox(height: 12),

              Text(
                isArabic
                    ? 'سيتم الاحتفاظ بسجل جلسات التركيز السابقة.'
                    : 'Your previous focus session history will be preserved.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                isArabic
                    ? 'لا يمكن التراجع عن هذا الإجراء.'
                    : 'This action cannot be undone.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),

            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(
                isArabic ? 'حذف الهدف ومهامه' : 'Delete goal and tasks',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted || cubit.isClosed) {
      return;
    }

    final success = await cubit.deleteGoal(goal.id);

    if (!context.mounted || cubit.isClosed) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,

        backgroundColor: success
            ? colors.primaryContainer
            : colors.errorContainer,

        content: Row(
          children: [
            Icon(
              success
                  ? Icons.check_circle_outline_rounded
                  : Icons.error_outline_rounded,
              color: success
                  ? colors.onPrimaryContainer
                  : colors.onErrorContainer,
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Text(
                success
                    ? (isArabic
                          ? 'تم حذف الهدف وجميع مهامه بنجاح.'
                          : 'Goal and linked tasks deleted successfully.')
                    : (isArabic
                          ? 'تعذر تأكيد الحذف. حدّث القائمة وحاول مرة أخرى.'
                          : 'Could not confirm deletion. Refresh and try again.'),
                style: TextStyle(
                  color: success
                      ? colors.onPrimaryContainer
                      : colors.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================================================
  // Screen
  // ==================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colors = theme.colorScheme;

    final cubit = context.read<TasksCubit>();

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        final busy = state.isLoading || state.isSaving || !state.isReady;

        final activeGoals = state.goals.where((item) => item.isActive).length;

        final completedGoals = state.goals
            .where((item) => item.isCompleted)
            .length;

        return Scaffold(
          appBar: AppBar(
            title: Text(isArabic ? 'أهدافي' : 'My Goals'),

            actions: [
              IconButton(
                tooltip: isArabic ? 'تحديث' : 'Refresh',

                onPressed: state.isLoading || state.isSaving
                    ? null
                    : cubit.initialize,

                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),

          floatingActionButton: FloatingActionButton.extended(
            onPressed: busy ? null : () => _openEditor(context),

            icon: const Icon(Icons.add_rounded),

            label: Text(isArabic ? 'هدف جديد' : 'New goal'),
          ),

          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: cubit.initialize,

              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),

                padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),

                children: [
                  // Header
                  Text(
                    isArabic ? 'حدد اتجاهك' : 'Your direction',
                    style: theme.textTheme.headlineMedium,
                  ),

                  const SizedBox(height: 8),

                  Text(
                    isArabic
                        ? 'خطوات صغيرة تصنع تقدمًا حقيقيًا.'
                        : 'Small actions. Meaningful progress.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Goals Statistics
                  Row(
                    children: [
                      Expanded(
                        child: _GoalMetricCard(
                          title: isArabic ? 'الأهداف النشطة' : 'Active goals',
                          value: activeGoals,
                          icon: Icons.flag_outlined,
                          color: colors.primary,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: _GoalMetricCard(
                          title: isArabic ? 'الأهداف المكتملة' : 'Completed',
                          value: completedGoals,
                          icon: Icons.check_circle_outline_rounded,
                          color: colors.tertiary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Loading Indicator
                  if (state.isLoading || state.isSaving) ...[
                    const LinearProgressIndicator(),

                    const SizedBox(height: 16),
                  ],

                  // Error State
                  if (state.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(
                        state.errorMessage!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.error,
                        ),
                      ),
                    ),

                  // Empty State
                  if (state.goals.isEmpty && state.isReady && !state.isLoading)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 48,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.flag_circle_outlined,
                            size: 72,
                            color: colors.primary,
                          ),

                          const SizedBox(height: 20),

                          Text(
                            isArabic
                                ? 'ابدأ بهدفك الأول'
                                : 'Create your first goal',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge,
                          ),

                          const SizedBox(height: 12),

                          Text(
                            isArabic
                                ? 'حدد هدفك وقسمه إلى مهام صغيرة '
                                      'وتابع تقدمك يومًا بعد يوم.'
                                : 'Define your goal, break it into '
                                      'small tasks and track your progress.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),

                          const SizedBox(height: 24),

                          FilledButton.icon(
                            onPressed: busy ? null : () => _openEditor(context),

                            icon: const Icon(Icons.add_rounded),

                            label: Text(isArabic ? 'إنشاء هدف' : 'Create goal'),
                          ),
                        ],
                      ),
                    ),

                  // Goals List
                  ...state.goals.map((goal) {
                    final tasks = state
                        .tasksForGoal(goal.id)
                        .where((item) => !item.isCancelled)
                        .toList();

                    final completed = tasks
                        .where((item) => item.isCompleted)
                        .length;

                    return GoalCard(
                      key: ValueKey(goal.id),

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

// ==================================================
// Goal Metric Card
// ==================================================

class _GoalMetricCard extends StatelessWidget {
  const _GoalMetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final int value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Card(
      margin: EdgeInsets.zero,

      child: Padding(
        padding: const EdgeInsets.all(18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),

              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),

              child: Icon(icon, color: color, size: 24),
            ),

            const SizedBox(height: 16),

            AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 300),

              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,

                  child: ScaleTransition(scale: animation, child: child),
                );
              },

              child: Text(
                '$value',
                key: ValueKey(value),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),

            const SizedBox(height: 6),

            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
