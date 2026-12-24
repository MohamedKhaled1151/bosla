import 'package:flutter/material.dart';

import '../../../../core/data/models/task/task_model.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';

import '../../logic/planner_state.dart';

class PlannerScheduledTasks extends StatelessWidget {
  const PlannerScheduledTasks({
    super.key,
    required this.state,
    required this.onEdit,
    required this.onStart,
    required this.onCreate,
  });

  final PlannerState state;

  final ValueChanged<TaskModel> onEdit;
  final ValueChanged<TaskModel> onStart;

  final VoidCallback onCreate;

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  DateTimeRange _range() {
    final selected = _dateOnly(state.selectedDate);

    final plan = state.selectedPlan;

    if (plan != null && state.viewMode != 'daily') {
      return DateTimeRange(
        start: _dateOnly(plan.startDate),
        end: _dateOnly(plan.endDate),
      );
    }

    switch (state.viewMode) {
      case 'weekly':
        final start = DateTime(
          selected.year,
          selected.month,
          selected.day - (selected.weekday % 7),
        );

        return DateTimeRange(
          start: start,

          end: DateTime(start.year, start.month, start.day + 6),
        );

      case 'monthly':
        return DateTimeRange(
          start: DateTime(selected.year, selected.month),

          end: DateTime(selected.year, selected.month + 1, 0),
        );

      default:
        return DateTimeRange(start: selected, end: selected);
    }
  }

  List<TaskModel> _tasks() {
    final range = _range();

    final displayed = <(String, DateTime)>{};

    for (final item in state.visibleItems) {
      final taskId = item.taskId;

      if (taskId == null || item.isCancelled || item.isSkipped) {
        continue;
      }

      displayed.add((taskId, _dateOnly(item.scheduledStart.toLocal())));
    }

    final unique = <String, TaskModel>{};

    for (final task in state.tasks) {
      final scheduled = task.scheduledDate;

      if (scheduled == null || task.isCancelled) {
        continue;
      }

      final date = _dateOnly(scheduled);

      if (date.isBefore(range.start) || date.isAfter(range.end)) {
        continue;
      }

      if (displayed.contains((task.id, date))) {
        continue;
      }

      unique[task.id] = task;
    }

    final result = unique.values.toList();

    result.sort((a, b) {
      final dateComparison = _dateOnly(
        a.scheduledDate!,
      ).compareTo(_dateOnly(b.scheduledDate!));

      if (dateComparison != 0) {
        return dateComparison;
      }

      final timeComparison = (a.scheduledTime ?? '99:99').compareTo(
        b.scheduledTime ?? '99:99',
      );

      if (timeComparison != 0) {
        return timeComparison;
      }

      return a.title.compareTo(b.title);
    });

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';

    final colors = context.colorScheme;

    final localizations = MaterialLocalizations.of(context);

    final tasks = _tasks();

    final completed = tasks.where((task) => task.isCompleted).length;

    final busy = state.isBusy || !state.isReady;

    final range = _range();

    final multipleDays = !DateUtils.isSameDay(range.start, range.end);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                ar ? 'المهام المجدولة' : 'Scheduled tasks',

                style: context.textTheme.titleLarge,
              ),
            ),

            IconButton(
              onPressed: busy ? null : onCreate,

              tooltip: ar ? 'إضافة مهمة' : 'Add task',

              icon: Icon(
                Icons.add_circle_outline_rounded,
                color: colors.primary,
              ),
            ),
          ],
        ),

        if (multipleDays)
          Text(
            '${localizations.formatShortDate(range.start)}'
            ' — '
            '${localizations.formatShortDate(range.end)}',

            style: context.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),

        AppSpacing.vertical12,

        if (tasks.isEmpty && !state.isLoading)
          AppCard(
            child: Column(
              children: [
                Icon(
                  Icons.event_available_outlined,

                  size: 36,
                  color: colors.primary,
                ),

                AppSpacing.vertical12,

                Text(
                  ar
                      ? 'لا توجد مهام إضافية في الفترة دي'
                      : 'No additional scheduled tasks',

                  textAlign: TextAlign.center,

                  style: context.textTheme.titleSmall,
                ),

                AppSpacing.vertical8,

                TextButton.icon(
                  onPressed: busy ? null : onCreate,

                  icon: const Icon(Icons.add),

                  label: Text(ar ? 'إضافة مهمة' : 'Add task'),
                ),
              ],
            ),
          ),

        if (tasks.isNotEmpty) ...[
          AppCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        ar
                            ? 'إنجاز المهام المعروضة'
                            : 'Scheduled task progress',

                        style: context.textTheme.titleSmall,
                      ),
                    ),

                    Text(
                      '$completed / ${tasks.length}',

                      style: context.textTheme.titleSmall?.copyWith(
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),

                AppSpacing.vertical12,

                AppLinearProgress(
                  progress: completed / tasks.length,

                  color: AppColors.success,
                ),
              ],
            ),
          ),

          AppSpacing.vertical16,

          for (final entry in tasks.indexed) ...[
            if (multipleDays &&
                (entry.$1 == 0 ||
                    !DateUtils.isSameDay(
                      tasks[entry.$1 - 1].scheduledDate,
                      entry.$2.scheduledDate,
                    ))) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),

                child: Text(
                  localizations.formatMediumDate(entry.$2.scheduledDate!),

                  style: context.textTheme.titleSmall?.copyWith(
                    color: colors.primary,
                  ),
                ),
              ),
            ],

            _ScheduledTaskCard(
              task: entry.$2,

              busy: busy,

              onEdit: () => onEdit(entry.$2),

              onStart: () => onStart(entry.$2),
            ),

            AppSpacing.vertical12,
          ],
        ],
      ],
    );
  }
}

class _ScheduledTaskCard extends StatelessWidget {
  const _ScheduledTaskCard({
    required this.task,
    required this.busy,
    required this.onEdit,
    required this.onStart,
  });

  final TaskModel task;

  final bool busy;

  final VoidCallback onEdit;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';

    final colors = context.colorScheme;

    final time = task.scheduledTime;

    final completedSteps = task.checklist
        .where((step) => step['done'] == true)
        .length;

    final estimate = task.estimatedDurationSeconds;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),

      child: Row(
        children: [
          SizedBox(
            width: 62,

            child: Column(
              children: [
                Icon(
                  task.isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.schedule_rounded,

                  color: task.isCompleted ? AppColors.success : colors.primary,

                  size: 21,
                ),

                AppSpacing.vertical4,

                FittedBox(
                  fit: BoxFit.scaleDown,

                  child: Text(
                    time != null && time.length >= 5
                        ? time.substring(0, 5)
                        : ar
                        ? 'أي وقت'
                        : 'Any time',

                    style: context.textTheme.labelSmall,
                  ),
                ),
              ],
            ),
          ),

          AppSpacing.horizontal8,

          Expanded(
            child: InkWell(
              onTap: busy ? null : onEdit,

              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      task.title,

                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,

                      style: context.textTheme.titleSmall?.copyWith(
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),

                    if (estimate != null || task.checklist.isNotEmpty) ...[
                      AppSpacing.vertical4,

                      Text(
                        [
                          if (estimate != null)
                            '${(estimate / 60).ceil()} '
                                '${ar ? "دقيقة" : "min"}',

                          if (task.checklist.isNotEmpty)
                            '$completedSteps/'
                                '${task.checklist.length} '
                                '${ar ? "خطوات" : "steps"}',
                        ].join(' · '),

                        style: context.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          if (!task.isCompleted)
            IconButton(
              tooltip: ar ? 'ابدأ المهمة' : 'Start task',

              onPressed: busy ? null : onStart,

              icon: Icon(
                Icons.play_circle_fill_rounded,

                color: colors.primary,
                size: 32,
              ),
            ),
        ],
      ),
    );
  }
}
