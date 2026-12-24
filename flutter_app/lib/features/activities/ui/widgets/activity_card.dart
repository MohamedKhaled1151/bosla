import 'package:flutter/material.dart';

import '../../../../core/widgets/animations/app_motion.dart';
import '../../../../core/data/models/activity/activity_model.dart';
import '../../../../core/themes/app_radius.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/widgets/cards/app_card.dart';

class ActivityCard extends StatelessWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    required this.onEdit,
    required this.onArchive,
    this.categoryName,
  });

  final ActivityModel activity;
  final String? categoryName;

  final VoidCallback onEdit;
  final VoidCallback onArchive;

  Color _activityColor() {
    final hex = activity.color.replaceFirst('#', '');

    return Color(int.tryParse('FF$hex', radix: 16) ?? 0xFF64748B);
  }

  IconData _activityIcon() {
    return switch (activity.icon) {
      'study' => Icons.school_outlined,
      'work' => Icons.work_outline,
      'exercise' => Icons.fitness_center,
      'reading' => Icons.menu_book_outlined,
      'coding' => Icons.code_rounded,
      'rest' => Icons.self_improvement_rounded,
      'sleep' => Icons.bedtime_outlined,
      _ => Icons.bolt_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final color = activity.isArchived
        ? theme.colorScheme.onSurfaceVariant
        : _activityColor();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: AppCard(
        padding: const EdgeInsets.all(14),
        onTap: onEdit,

        child: Row(
          children: [
            AnimatedContainer(
              duration: AppMotion.duration(context),

              height: 54,
              width: 54,

              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.lg),

                border: Border.all(color: color.withValues(alpha: 0.15)),
              ),

              child: Icon(_activityIcon(), color: color, size: 27),
            ),

            AppSpacing.horizontal16,

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    activity.name,

                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  AppSpacing.vertical4,

                  Text(
                    categoryName ??
                        activity.description ??
                        (isArabic ? 'نشاط شخصي' : 'Personal activity'),

                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,

                    style: theme.textTheme.bodySmall,
                  ),

                  if (activity.isArchived) ...[
                    AppSpacing.vertical8,

                    Text(
                      isArabic ? 'مؤرشف' : 'Archived',

                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ],
              ),
            ),

            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded),

              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else if (value == 'archive') {
                  onArchive();
                }
              },

              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'edit',

                  child: Text(isArabic ? 'تعديل' : 'Edit'),
                ),

                PopupMenuItem(
                  value: 'archive',

                  child: Text(
                    activity.isArchived
                        ? (isArabic ? 'استعادة' : 'Restore')
                        : (isArabic ? 'أرشفة' : 'Archive'),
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
