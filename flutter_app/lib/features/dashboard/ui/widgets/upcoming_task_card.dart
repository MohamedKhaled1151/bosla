import 'package:flutter/material.dart';

import '../../../../core/data/models/task/task_model.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';

class UpcomingTaskCard extends StatelessWidget {
  const UpcomingTaskCard({
    super.key,
    required this.task,
    required this.onStart,
    required this.enabled,
  });

  final TaskModel task;
  final VoidCallback onStart;
  final bool enabled;

  String _duration(bool arabic) {
    final seconds = task.estimatedDurationSeconds;

    if (seconds == null || seconds <= 0) {
      return arabic ? 'بدون مدة محددة' : 'No time estimate';
    }

    final minutes = (seconds / 60).ceil();

    final hours = minutes ~/ 60;

    final remaining = minutes % 60;

    if (hours == 0) {
      return arabic ? '$minutes دقيقة' : '$minutes min';
    }

    return arabic ? '$hours س $remaining د' : '${hours}h ${remaining}m';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final typography = context.textTheme;

    final arabic = Localizations.localeOf(context).languageCode == 'ar';

    final completed = task.isCompleted;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Row(
          children: [
            SizedBox(
              width: 55,
              child: Text(
                task.scheduledTime ?? '--:--',
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: typography.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: completed ? colors.onSurfaceVariant : colors.onSurface,
                ),
              ),
            ),

            AppSpacing.horizontal12,

            Container(width: 1, height: 38, color: colors.outline),

            AppSpacing.horizontal12,

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: typography.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: completed
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                      decoration: completed ? TextDecoration.lineThrough : null,
                    ),
                  ),

                  AppSpacing.vertical4,

                  Text(
                    completed
                        ? (arabic ? 'تم الإنجاز' : 'Completed')
                        : _duration(arabic),
                    style: typography.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),

            if (completed)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 21,
              )
            else
              IconButton(
                tooltip: context.l10n.startFocus,
                onPressed: enabled ? onStart : null,
                icon: const Icon(Icons.play_arrow_rounded),
                color: colors.primary,
              ),
          ],
        ),
      ),
    );
  }
}
