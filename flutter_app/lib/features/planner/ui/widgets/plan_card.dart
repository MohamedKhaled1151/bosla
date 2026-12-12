import 'package:flutter/material.dart';

import '../../../../core/data/models/planner/plan_model.dart';

class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.plan,
    required this.progress,
    required this.plannedMinutes,
    required this.completedCount,
    required this.totalItems,
    required this.isBusy,
    required this.onEdit,
    required this.onDelete,
    required this.onStatusChanged,
  });

  final PlanModel plan;

  final double progress;

  final int plannedMinutes;
  final int completedCount;
  final int totalItems;

  final bool isBusy;

  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<String> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Expanded(
                  child: Text(plan.title, style: theme.textTheme.titleLarge),
                ),

                PopupMenuButton<String>(
                  enabled: !isBusy,

                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit();
                    } else if (value == 'delete') {
                      onDelete();
                    } else {
                      onStatusChanged(value);
                    }
                  },

                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit plan')),
                    PopupMenuItem(value: 'active', child: Text('Activate')),
                    PopupMenuItem(value: 'completed', child: Text('Complete')),
                    PopupMenuItem(
                      value: 'cancelled',
                      child: Text('Cancel plan'),
                    ),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),

            Text('${plan.planType.toUpperCase()} · ${plan.status}'),

            const SizedBox(height: 16),

            Row(
              children: [
                const Text('Plan progress'),

                const Spacer(),

                Text(
                  '${(progress * 100).round()}%',
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),

            const SizedBox(height: 10),

            LinearProgressIndicator(value: progress),

            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: _Metric(
                    title: 'Planned',
                    value: '${plannedMinutes ~/ 60}h ${plannedMinutes % 60}m',
                  ),
                ),

                Expanded(
                  child: _Metric(
                    title: 'Completed',
                    value: '$completedCount/$totalItems',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.titleLarge),

        const SizedBox(height: 6),

        Text(title),
      ],
    );
  }
}
