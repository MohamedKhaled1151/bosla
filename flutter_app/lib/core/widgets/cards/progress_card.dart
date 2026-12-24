import 'package:flutter/material.dart';

import '../../themes/app_spacing.dart';
import '../indicators/linear_progress.dart';

import 'app_card.dart';

class ProgressCard extends StatelessWidget {
  const ProgressCard({
    super.key,
    required this.title,
    required this.progress,
    this.subtitle,
    this.progressColor,
    this.onTap,
  });

  final String title;
  final double progress;
  final String? subtitle;
  final Color? progressColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = progressColor ?? theme.colorScheme.primary;

    final value = progress.isFinite ? progress.clamp(0.0, 1.0).toDouble() : 0.0;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),

              Text(
                '${(value * 100).round()}%',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),

          AppSpacing.vertical16,

          AppLinearProgress(progress: value, height: 8, color: color),

          if (subtitle != null) ...[
            AppSpacing.vertical12,

            Text(subtitle!, style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}
