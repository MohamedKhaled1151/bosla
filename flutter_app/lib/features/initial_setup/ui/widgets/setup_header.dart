import 'package:flutter/material.dart';

import '../../../../core/widgets/animations/app_motion.dart';
import '../../../../core/themes/app_radius.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';

class SetupHeader extends StatelessWidget {
  const SetupHeader({
    super.key,
    required this.step,
    required this.totalSteps,
    required this.title,
    required this.description,
    required this.icon,
  });

  final int step;
  final int totalSteps;
  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final progress = totalSteps <= 0
        ? 0.0
        : ((step + 1) / totalSteps).clamp(0.0, 1.0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            Text(
              isArabic
                  ? 'الخطوة ${step + 1} من $totalSteps'
                  : 'STEP ${step + 1} OF $totalSteps',

              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.primary,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),

            const Spacer(),

            Text(
              '${(progress * 100).round()}%',

              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.primary,
              ),
            ),
          ],
        ),

        AppSpacing.vertical12,

        AppLinearProgress(progress: progress, height: 6),

        AppSpacing.vertical32,

        FadeSlide(
          key: ValueKey(step),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Container(
                height: 76,
                width: 76,

                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.10),

                  borderRadius: BorderRadius.circular(AppRadius.xl),

                  border: Border.all(
                    color: colors.primary.withValues(alpha: 0.18),
                  ),

                  boxShadow: [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.10),
                      blurRadius: 24,
                    ),
                  ],
                ),

                child: Icon(icon, size: 36, color: colors.primary),
              ),

              AppSpacing.vertical24,

              Text(
                title,

                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),

              AppSpacing.vertical12,

              Text(
                description,

                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),

        AppSpacing.vertical32,
      ],
    );
  }
}
