import 'package:flutter/material.dart';

import '../animations/app_motion.dart';
import '../../themes/app_spacing.dart';
import '../../themes/app_radius.dart';

import 'app_card.dart';

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.iconColor,
    this.subtitle,
    this.subtitleColor,
    this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color? iconColor;
  final String? subtitle;
  final Color? subtitleColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = iconColor ?? colors.primary;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, color: accent, size: 23),
          ),

          AppSpacing.vertical12,

          Text(title, style: theme.textTheme.bodyMedium),

          AppSpacing.vertical4,

          AnimatedSwitcher(
            duration: AppMotion.duration(context),
            layoutBuilder: (currentChild, previousChildren) {
              return Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [...previousChildren, ?currentChild],
              );
            },
            child: Text(
              value,
              key: ValueKey(value),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          if (subtitle != null) ...[
            AppSpacing.vertical8,

            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(color: subtitleColor),
            ),
          ],
        ],
      ),
    );
  }
}
