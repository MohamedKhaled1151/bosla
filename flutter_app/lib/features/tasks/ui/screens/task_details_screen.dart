
import 'package:flutter/material.dart';
import 'package:flutter_app/features/tasks/ui/screens/task_editor_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/task/task_model.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';

import '../../logic/tasks_cubit.dart';
import '../../logic/tasks_state.dart';

import '../widgets/task_checklist.dart';
import '../widgets/task_time_summary.dart';
import '../widgets/task_completion_sheet.dart';


class TaskDetailsScreen extends StatelessWidget {
  const TaskDetailsScreen({
    super.key,
    required this.taskId,
    this.projectName,
    this.canStartFocus = false,
  });

  final String taskId;
  final String? projectName;
  final bool canStartFocus;

  Future<void> _edit(
      BuildContext context,
      TaskModel task,
      ) async {
    final cubit = context.read<TasksCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: cubit,

          child: TaskEditorScreen(
            task: task,
          ),
        ),
      ),
    );
  }

  Future<void> _complete(
      BuildContext context,
      TaskModel task,
      ) async {
    final cubit = context.read<TasksCubit>();

    if (cubit.state.isSaving || cubit.state.isLoading) {
      return;
    }

    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final remaining = task.checklist
        .where((step) => step['done'] != true)
        .length;

    if (!task.isCompleted && remaining > 0) {
      final confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              isArabic ? 'إنهاء المهمة؟' : 'Complete task?',
            ),

            content: Text(
              isArabic
                  ? 'لسه عندك $remaining خطوات غير مكتملة. عاوز تنهي المهمة؟'
                  : 'You still have $remaining unfinished steps. Complete the task?',
            ),

            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },

                child: Text(
                  isArabic ? 'رجوع' : 'Cancel',
                ),
              ),

              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },

                child: Text(
                  isArabic ? 'إنهاء' : 'Complete',
                ),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !context.mounted) {
        return;
      }
    }

    if (cubit.isClosed) return;

    final success = await cubit.toggleTaskCompleted(task);

    if (!context.mounted || cubit.isClosed || !success) {
      return;
    }

    final updated = cubit.state.tasks
        .where((item) => item.id == task.id)
        .firstOrNull;

    if (updated == null || !updated.isCompleted) return;

    final goalId = updated.goalId;

    await TaskCompletionSheet.show(
      context,

      task: updated,

      goalName: cubit.state.goalName(goalId),

      goalProgress: goalId == null
          ? null
          : cubit.state.goalProgress(goalId),
    );

    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  String _priority(
      String value,
      bool isArabic,
      ) {
    switch (value) {
      case 'high':
        return isArabic ? 'مرتفعة' : 'High';

      case 'low':
        return isArabic ? 'منخفضة' : 'Low';

      case 'medium':
        return isArabic ? 'متوسطة' : 'Medium';

      default:
        return value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final colors = context.colorScheme;

    final localizations = MaterialLocalizations.of(context);

    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        final task = state.tasks
            .where((item) => item.id == taskId)
            .firstOrNull;

        if (task == null) {
          return Scaffold(
            appBar: AppBar(),

            body: Center(
              child: Text(
                isArabic
                    ? 'المهمة غير متاحة'
                    : 'Task unavailable',
              ),
            ),
          );
        }

        final busy =
            state.isLoading || state.isSaving || !state.isReady;

        final activity = state.activityName(task.activityId);

        final goal = state.goalName(task.goalId);

        final dueAt = task.dueAt?.toLocal();

        return Scaffold(
          appBar: AppBar(
            title: Text(
              isArabic ? 'تفاصيل المهمة' : 'Task details',
            ),

            actions: [
              IconButton(
                tooltip: context.l10n.edit,

                onPressed: busy
                    ? null
                    : () => _edit(context, task),

                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),

          body: SafeArea(
            child: ListView(
              padding: AppSpacing.screenPadding,

              children: [
                if (state.isSaving) ...[
                  const LinearProgressIndicator(),

                  AppSpacing.vertical16,
                ],

                Text(
                  task.title,

                  style: context.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),

                AppSpacing.vertical12,

                Wrap(
                  spacing: 8,
                  runSpacing: 8,

                  children: [
                    Chip(
                      avatar: const Icon(
                        Icons.flag_outlined,
                        size: 17,
                      ),

                      label: Text(
                        _priority(task.priority, isArabic),
                      ),
                    ),

                    if (task.isCompleted)
                      Chip(
                        avatar: const Icon(
                          Icons.check_circle_outline_rounded,
                          color: AppColors.success,
                          size: 17,
                        ),

                        label: Text(
                          isArabic ? 'مكتملة' : 'Completed',
                        ),
                      ),

                    if (task.isInProgress)
                      Chip(
                        avatar: Icon(
                          Icons.timelapse_rounded,
                          color: colors.primary,
                          size: 17,
                        ),

                        label: Text(
                          isArabic
                              ? 'قيد التنفيذ'
                              : 'In progress',
                        ),
                      ),

                    if (task.isCancelled)
                      Chip(
                        label: Text(
                          isArabic ? 'ملغاة' : 'Cancelled',
                        ),
                      ),
                  ],
                ),

                if (task.description?.trim().isNotEmpty == true)
                  ...[
                    AppSpacing.vertical16,

                    Text(
                      task.description!,

                      style: context.textTheme.bodyLarge?.copyWith(
                        height: 1.6,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],

                AppSpacing.vertical24,

                TaskTimeSummary(task: task),

                if (task.checklist.isNotEmpty) ...[
                  AppSpacing.vertical16,

                  TaskChecklist(
                    task: task,
                    isBusy: busy,
                  ),
                ],

                if (activity != null ||
                    goal != null ||
                    projectName != null ||
                    task.scheduledDate != null ||
                    dueAt != null) ...[
                  AppSpacing.vertical16,

                  AppCard(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,

                      children: [
                        Text(
                          isArabic
                              ? 'معلومات المهمة'
                              : 'Task information',

                          style: context.textTheme.titleMedium,
                        ),

                        if (projectName != null &&
                            task.projectId != null)
                          _DetailRow(
                            icon: Icons.work_outline_rounded,

                            label: isArabic
                                ? 'المشروع'
                                : 'Project',

                            value: projectName!,
                          ),

                        if (activity != null)
                          _DetailRow(
                            icon: Icons.category_outlined,

                            label: isArabic
                                ? 'النشاط'
                                : 'Activity',

                            value: activity,
                          ),

                        if (goal != null)
                          _DetailRow(
                            icon: Icons.flag_outlined,

                            label: isArabic
                                ? 'الهدف'
                                : 'Goal',

                            value: goal,
                          ),

                        if (task.scheduledDate != null)
                          _DetailRow(
                            icon: Icons.calendar_month_outlined,

                            label: isArabic
                                ? 'موعد التنفيذ'
                                : 'Scheduled',

                            value: [
                              localizations.formatShortDate(
                                task.scheduledDate!,
                              ),

                              if (task.scheduledTime != null)
                                task.scheduledTime!,
                            ].join(' · '),
                          ),

                        if (dueAt != null)
                          _DetailRow(
                            icon: Icons.alarm_rounded,

                            label: isArabic
                                ? 'آخر موعد'
                                : 'Deadline',

                            value:
                            '${localizations.formatShortDate(dueAt)} · '
                                '${TimeOfDay.fromDateTime(dueAt).format(context)}',
                          ),
                      ],
                    ),
                  ),
                ],

                if (state.errorMessage != null) ...[
                  AppSpacing.vertical16,

                  Text(
                    state.errorMessage!,

                    style: TextStyle(color: colors.error),
                  ),
                ],

                AppSpacing.vertical24,
              ],
            ),
          ),

          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),

              child: Column(
                mainAxisSize: MainAxisSize.min,

                crossAxisAlignment: CrossAxisAlignment.stretch,

                children: [
                  if (!task.isCompleted &&
                      !task.isCancelled &&
                      canStartFocus) ...[
                    FilledButton.icon(
                      onPressed: busy
                          ? null
                          : () {
                        Navigator.of(context).pop('start');
                      },

                      icon: const Icon(
                        Icons.play_arrow_rounded,
                      ),

                      label: Text(
                        isArabic ? 'ابدأ الجلسة' : 'Start session',
                      ),
                    ),

                    AppSpacing.vertical8,
                  ],

                  if (!task.isCancelled)
                    OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => _complete(context, task),

                      icon: Icon(
                        task.isCompleted
                            ? Icons.replay_rounded
                            : Icons.check_circle_outline_rounded,

                        color: AppColors.success,
                      ),

                      label: Text(
                        task.isCompleted
                            ? (isArabic
                            ? 'إعادة فتح المهمة'
                            : 'Reopen task')
                            : (isArabic
                            ? 'إنهاء المهمة'
                            : 'Complete task'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),

      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: context.colorScheme.primary,
          ),

          AppSpacing.horizontal12,

          Expanded(
            child: Text(
              label,

              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),

          AppSpacing.horizontal8,

          Flexible(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: context.textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}