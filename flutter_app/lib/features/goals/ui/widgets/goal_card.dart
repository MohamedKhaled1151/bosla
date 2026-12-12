import 'package:flutter/material.dart';

import '../../../../core/data/models/goal/goal_model.dart';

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

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  child: Icon(
                    goal.isCompleted
                        ? Icons.check_circle_outline
                        : Icons.track_changes,
                  ),
                ),

                const SizedBox(width: 12),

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
              const SizedBox(height: 12),
              Text(goal.description!),
            ],

            const SizedBox(height: 16),

            Row(
              children: [
                Text('$completedTasks/$totalTasks tasks'),
                const Spacer(),
                Text(
                  '${(progress * 100).round()}%',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),

            const SizedBox(height: 10),

            LinearProgressIndicator(value: progress),

            const SizedBox(height: 16),

            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(goal.priority.toUpperCase()),
                Text(goal.status),
                if (goal.targetDate != null)
                  Text(
                    MaterialLocalizations.of(
                      context,
                    ).formatMediumDate(goal.targetDate!),
                  ),
              ],
            ),

            const SizedBox(height: 12),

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
