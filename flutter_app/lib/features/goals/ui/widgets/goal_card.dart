import 'package:flutter/material.dart';

import '../../../../core/data/models/goal/goal_model.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';

class GoalCard extends StatelessWidget {
  const GoalCard({
    super.key,
    required this.goal,
    required this.progress,
    required this.completedTasks,
    required this.totalTasks,
    required this.isBusy,
    required this.onEdit,
    required this.onAddTask,
    required this.onDelete,
    required this.onStatusChanged,
  });

  final GoalModel goal;
  final double progress;

  final int completedTasks;
  final int totalTasks;

  final bool isBusy;

  final VoidCallback onEdit;
  final VoidCallback onAddTask;
  final VoidCallback onDelete;

  final ValueChanged<String> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final accent = goal.isCompleted
        ? AppColors.success
        : theme.colorScheme.primary;

    final safeProgress = progress.isFinite
        ? progress.clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),

      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: accent.withValues(alpha: 0.12),
                  foregroundColor: accent,

                  child: Icon(
                    goal.isCompleted
                        ? Icons.check_circle_outline
                        : Icons.track_changes,
                  ),
                ),

                AppSpacing.horizontal12,

                Expanded(
                  child: Text(goal.title, style: theme.textTheme.titleLarge),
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

                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'active', child: Text('Activate')),
                    PopupMenuItem(value: 'paused', child: Text('Pause')),
                    PopupMenuItem(value: 'completed', child: Text('Complete')),
                    PopupMenuItem(
                      value: 'cancelled',
                      child: Text('Cancel goal'),
                    ),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),

            if (goal.description != null) ...[
              AppSpacing.vertical12,
              Text(goal.description!),
            ],

            AppSpacing.vertical16,

            Row(
              children: [
                Expanded(
                  child: Text(
                    '$completedTasks/$totalTasks tasks',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),

                Text(
                  '${(safeProgress * 100).round()}%',

                  style: theme.textTheme.titleMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),

            AppSpacing.vertical12,

            AppLinearProgress(progress: safeProgress, height: 8, color: accent),

            AppSpacing.vertical16,

            Wrap(
              spacing: 10,
              runSpacing: 8,

              children: [
                Chip(
                  label: Text(goal.priority.toUpperCase()),
                  visualDensity: VisualDensity.compact,
                ),

                Chip(
                  label: Text(goal.status),
                  visualDensity: VisualDensity.compact,
                ),

                if (goal.targetDate != null)
                  Chip(
                    avatar: const Icon(Icons.calendar_today_outlined, size: 15),

                    label: Text(
                      MaterialLocalizations.of(
                        context,
                      ).formatMediumDate(goal.targetDate!),
                    ),

                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),

            AppSpacing.vertical12,

            TextButton.icon(
              onPressed: isBusy || !goal.isActive ? null : onAddTask,

              icon: const Icon(Icons.add),
              label: const Text('Add Task'),
            ),
          ],
        ),
      ),
    );
  }
}
