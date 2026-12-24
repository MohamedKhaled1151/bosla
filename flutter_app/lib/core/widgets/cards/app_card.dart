import 'package:flutter/material.dart';

import '../animations/app_motion.dart';
import '../../themes/app_radius.dart';
import '../../themes/app_spacing.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = AppSpacing.cardPadding,
    this.backgroundColor,
    this.borderColor,
    this.onTap,
    this.width,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AnimatedPress(
      enabled: onTap != null,
      scale: 0.985,
      child: SizedBox(
        width: width,
        child: Card(
          clipBehavior: Clip.antiAlias,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          color: backgroundColor ?? colors.surfaceContainer,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.cardRadius,
            side: BorderSide(color: borderColor ?? colors.outline),
          ),
          child: InkWell(
            onTap: onTap == null
                ? null
                : () {
                    AppMotion.tap();
                    onTap?.call();
                  },
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
