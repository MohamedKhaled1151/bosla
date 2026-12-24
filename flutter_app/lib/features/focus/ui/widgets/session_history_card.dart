import 'package:flutter/material.dart';

import '../../../../core/data/models/focus/focus_session_model.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_radius.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/widgets/cards/app_card.dart';

class SessionHistoryCard extends StatelessWidget {
  const SessionHistoryCard({
    super.key,
    required this.session,
    required this.activityName,
    required this.onTap,
  });

  final FocusSessionModel session;
  final String activityName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final date = session.startedAt.toLocal();

    final formattedDate = MaterialLocalizations.of(
      context,
    ).formatMediumDate(date);

    final formattedTime = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(date));

    final statusColor = switch (session.status) {
      'completed' => AppColors.success,
      'cancelled' => AppColors.error,
      'paused' => AppColors.warning,
      _ => AppColors.primaryLight,
    };

    final status = switch (session.status) {
      'completed' => isArabic ? 'مكتملة' : 'Completed',
      'cancelled' => isArabic ? 'ملغاة' : 'Cancelled',
      'paused' => isArabic ? 'متوقفة' : 'Paused',
      'running' => isArabic ? 'نشطة' : 'Running',
      _ => session.status,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),

      child: AppCard(
        onTap: onTap,

        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,

              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),

              child: Icon(
                session.isFocus
                    ? Icons.center_focus_strong_rounded
                    : Icons.timer_outlined,

                color: statusColor,
              ),
            ),

            AppSpacing.horizontal12,

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(activityName, style: theme.textTheme.titleMedium),

                  AppSpacing.vertical8,

                  Text(
                    '$formattedDate · $formattedTime',

                    style: theme.textTheme.bodySmall,
                  ),

                  AppSpacing.vertical4,

                  Text(session.sessionType, style: theme.textTheme.labelSmall),
                ],
              ),
            ),

            AppSpacing.horizontal8,

            Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),

                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),

                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),

                  child: Text(
                    status,

                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColor,
                    ),
                  ),
                ),

                AppSpacing.vertical8,

                Icon(
                  Icons.chevron_right_rounded,

                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
