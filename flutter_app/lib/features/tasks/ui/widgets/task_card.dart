import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/task/task_model.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';

import '../../logic/tasks_cubit.dart';

import '../screens/task_details_screen.dart';

import 'task_completion_sheet.dart';

class TaskCard extends StatefulWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.isBusy,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onStatusChanged,
    this.onStartFocus,
    this.activityName,
    this.goalName,
    this.projectName,
  });

  final TaskModel task;

  final bool isBusy;

  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  final VoidCallback? onStartFocus;

  final ValueChanged<String> onStatusChanged;

  final String? activityName;
  final String? goalName;
  final String? projectName;

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard> {
  Future<void> _openDetails() async {
    final cubit = context.read<TasksCubit>();

    final taskId = widget.task.id;

    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => BlocProvider.value(
          value: cubit,

          child: TaskDetailsScreen(
            taskId: taskId,

            projectName: widget.projectName,

            canStartFocus: widget.onStartFocus != null,
          ),
        ),
      ),
    );

    if (!mounted ||
        cubit.isClosed ||
        widget.task.id != taskId) {
      return;
    }

    if (result == 'start' &&
        !widget.task.isCompleted &&
        !widget.task.isCancelled) {
      widget.onStartFocus?.call();
    }
  }

  Future<void> _toggle() async {
    final task = widget.task;

    if (widget.isBusy || task.isCancelled) return;

    if (task.isCompleted) {
      widget.onToggle();
      return;
    }

    final cubit = context.read<TasksCubit>();

    final navigator = Navigator.of(context);

    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final remaining = task.checklist
        .where((step) => step['done'] != true)
        .length;

    if (remaining > 0) {
      final confirmed = await showDialog<bool>(
        context: context,

        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              isArabic ? 'إنهاء المهمة؟' : 'Complete task?',
            ),

            content: Text(
              isArabic
                  ? 'يوجد $remaining خطوات غير مكتملة.'
                  : 'There are $remaining unfinished steps.',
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

      if (confirmed != true || !mounted) return;
    }

    if (cubit.isClosed) return;

    final success = await cubit.toggleTaskCompleted(task);

    if (!success || cubit.isClosed || !navigator.mounted) {
      return;
    }

    final updated = cubit.state.tasks
        .where((item) => item.id == task.id)
        .firstOrNull;

    if (updated == null || !updated.isCompleted) {
      return;
    }

    final goalId = updated.goalId;

    await TaskCompletionSheet.show(
      navigator.context,

      task: updated,

      goalName: cubit.state.goalName(goalId),

      goalProgress: goalId == null
          ? null
          : cubit.state.goalProgress(goalId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;

    final colors = context.colorScheme;

    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final closed = task.isCompleted || task.isCancelled;

    final totalSteps = task.checklist.length;

    final doneSteps = task.checklist
        .where((step) => step['done'] == true)
        .length;

    final metadata = <String>[
      if (task.isInProgress)
        isArabic ? 'قيد التنفيذ' : 'In progress',

      if (task.isCancelled)
        isArabic ? 'ملغاة' : 'Cancelled',

      if (task.isOverdue && !closed)
        isArabic ? 'متأخرة' : 'Overdue',

      if (widget.projectName != null)
        widget.projectName!
      else if (widget.activityName != null)
        widget.activityName!,

      if (task.scheduledDate != null)
        MaterialLocalizations.of(context).formatShortDate(
          task.scheduledDate!,
        ),

      if (task.scheduledTime != null)
        task.scheduledTime!,

      if (task.estimatedDurationSeconds != null)
        '${(task.estimatedDurationSeconds! / 60).ceil()} '
            '${isArabic ? "د" : "min"}',
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: AppCard(
        padding: const EdgeInsets.all(8),

        borderColor: task.isInProgress
            ? colors.primary.withValues(alpha: 0.45)
            : null,

        child: Column(
          children: [
            Row(
              children: [
                Checkbox(
                  value: task.isCompleted,

                  activeColor: AppColors.success,

                  shape: const CircleBorder(),

                  onChanged: widget.isBusy || task.isCancelled
                      ? null
                      : (_) => _toggle(),
                ),

                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),

                    onTap: widget.isBusy ? null : _openDetails,

                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),

                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,

                        children: [
                          Text(
                            task.title,

                            maxLines: 2,

                            overflow: TextOverflow.ellipsis,

                            style: context.textTheme.titleSmall
                                ?.copyWith(
                              fontWeight: FontWeight.w600,

                              decoration: closed
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,

                              color: closed
                                  ? colors.onSurfaceVariant
                                  : colors.onSurface,
                            ),
                          ),

                          if (metadata.isNotEmpty) ...[
                            AppSpacing.vertical4,

                            Text(
                              metadata.join(' · '),

                              maxLines: 2,

                              overflow: TextOverflow.ellipsis,

                              style: context.textTheme.bodySmall
                                  ?.copyWith(
                                color: task.isOverdue && !closed
                                    ? colors.error
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                if (!closed && widget.onStartFocus != null)
                  IconButton(
                    tooltip: context.l10n.startFocus,

                    onPressed: widget.isBusy
                        ? null
                        : widget.onStartFocus,

                    icon: Icon(
                      Icons.play_circle_fill_rounded,

                      size: 32,

                      color: colors.primary,
                    ),
                  ),

                PopupMenuButton<String>(
                  enabled: !widget.isBusy,

                  icon: const Icon(
                    Icons.more_vert_rounded,
                    size: 21,
                  ),

                  onSelected: (value) {
                    switch (value) {
                      case 'details':
                        _openDetails();
                        break;

                      case 'edit':
                        widget.onEdit();
                        break;

                      case 'delete':
                        widget.onDelete();
                        break;

                      case 'completed':
                        _toggle();
                        break;

                      default:
                        widget.onStatusChanged(value);
                    }
                  },

                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'details',

                      child: Text(
                        isArabic ? 'التفاصيل' : 'Details',
                      ),
                    ),

                    PopupMenuItem(
                      value: 'edit',
                      child: Text(context.l10n.edit),
                    ),

                    if (!closed && !task.isInProgress)
                      PopupMenuItem(
                        value: 'in_progress',

                        child: Text(
                          isArabic
                              ? 'قيد التنفيذ'
                              : 'In progress',
                        ),
                      ),

                    if (!closed)
                      PopupMenuItem(
                        value: 'completed',

                        child: Text(
                          isArabic
                              ? 'إنهاء المهمة'
                              : 'Complete task',
                        ),
                      ),

                    if (!task.isPending)
                      PopupMenuItem(
                        value: 'pending',

                        child: Text(
                          isArabic ? 'إعادة فتح' : 'Reopen',
                        ),
                      ),

                    if (!task.isCancelled)
                      PopupMenuItem(
                        value: 'cancelled',

                        child: Text(
                          isArabic
                              ? 'إلغاء المهمة'
                              : 'Cancel task',
                        ),
                      ),

                    PopupMenuItem(
                      value: 'delete',

                      child: Text(
                        context.l10n.delete,

                        style: TextStyle(
                          color: colors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            if (totalSteps > 0 && !task.isCancelled)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  12,
                  4,
                  12,
                  8,
                ),

                child: Row(
                  children: [
                    Expanded(
                      child: AppLinearProgress(
                        progress: doneSteps / totalSteps,

                        height: 5,

                        color: AppColors.success,
                      ),
                    ),

                    AppSpacing.horizontal12,

                    Text(
                      '$doneSteps/$totalSteps',

                      style: context.textTheme.labelSmall?.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}