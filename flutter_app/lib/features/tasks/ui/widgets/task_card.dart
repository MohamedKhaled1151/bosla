import 'package:flutter/material.dart';

import '../../../../core/data/models/task/task_model.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/widgets/cards/app_card.dart';

class TaskCard extends StatelessWidget {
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
  });

  final TaskModel task;
  final bool isBusy;

  final String? activityName;
  final String? goalName;

  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onStartFocus;

  final ValueChanged<String> onStatusChanged;

  Color _priorityColor(BuildContext context) {
    return switch (task.priority) {
      'high' => context.colorScheme.error,
      'medium' => AppColors.warning,
      _ => AppColors.success,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: task.isCompleted,
                    onChanged: isBusy || task.isCancelled
                        ? null
                        : (_) => onToggle(),
                  ),

                  Expanded(
                    child: InkWell(
                      onTap: isBusy ? null : onEdit,

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: context.textTheme.titleMedium?.copyWith(
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),

                          if (task.description != null &&
                              task.description!.isNotEmpty) ...[
                            AppSpacing.vertical8,

                            Text(
                              task.description!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],

                          AppSpacing.vertical12,

                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Text(
                                task.priority.toUpperCase(),
                                style: context.textTheme.labelSmall?.copyWith(
                                  color: _priorityColor(context),
                                ),
                              ),

                              Text(task.status.replaceAll('_', ' ')),

                              if (activityName != null) Text(activityName!),

                              if (goalName != null) Text(goalName!),

                              if (task.estimatedDurationSeconds != null)
                                Text(
                                  '${(task.estimatedDurationSeconds! / 60).ceil()} min',
                                ),
                            ],
                          ),

                          if (task.dueAt != null) ...[
                            AppSpacing.vertical8,

                            Text(
                              'Due: ${MaterialLocalizations.of(context).formatMediumDate(task.dueAt!.toLocal())}',

                              style: context.textTheme.bodySmall?.copyWith(
                                color: task.isOverdue
                                    ? context.colorScheme.error
                                    : null,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  PopupMenuButton<String>(
                    enabled: !isBusy,

                    onSelected: (value) {
                      switch (value) {
                        case 'edit':
                          onEdit();
                          break;

                        case 'delete':
                          onDelete();
                          break;

                        default:
                          onStatusChanged(value);
                      }
                    },

                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(context.l10n.edit),
                      ),

                      const PopupMenuItem(
                        value: 'pending',
                        child: Text('Mark pending'),
                      ),

                      const PopupMenuItem(
                        value: 'in_progress',
                        child: Text('In progress'),
                      ),

                      PopupMenuItem(
                        value: 'completed',
                        child: Text(context.l10n.done),
                      ),

                      const PopupMenuItem(
                        value: 'cancelled',
                        child: Text('Cancel task'),
                      ),

                      PopupMenuItem(
                        value: 'delete',
                        child: Text(context.l10n.delete),
                      ),
                    ],
                  ),
                ],
              ),

              if (!task.isCompleted &&
                  !task.isCancelled &&
                  onStartFocus != null) ...[
                AppSpacing.vertical12,

                const Divider(),

                TextButton.icon(
                  onPressed: isBusy ? null : onStartFocus,

                  icon: const Icon(Icons.play_circle_outline),

                  label: Text(context.l10n.startFocus),
                ),
              ],
            ],
          ),
        ),

        AppSpacing.vertical12,
      ],
    );
  }
}
