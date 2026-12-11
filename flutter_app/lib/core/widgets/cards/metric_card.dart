import 'package:flutter/material.dart';

import '../../themes/app_spacing.dart';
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

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor ?? colors.primary, size: 28),
          AppSpacing.vertical12,
          Text(title, style: theme.textTheme.bodyMedium),
          AppSpacing.vertical4,
          Text(value, style: theme.textTheme.headlineSmall),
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
