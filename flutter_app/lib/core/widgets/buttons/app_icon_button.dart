import 'package:flutter/material.dart';

import '../animations/app_motion.dart';
import '../../themes/app_radius.dart';

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.color,
    this.backgroundColor,
    this.size = 48,
    this.iconSize = 24,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color? color;
  final Color? backgroundColor;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AnimatedPress(
      enabled: onPressed != null,
      scale: 0.94,
      child: SizedBox(
        width: size,
        height: size,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed == null
              ? null
              : () {
                  AppMotion.tap();
                  onPressed?.call();
                },
          icon: Icon(icon, size: iconSize),
          style: IconButton.styleFrom(
            foregroundColor: color ?? colors.onSurface,
            backgroundColor: backgroundColor ?? colors.surfaceContainer,
            shape: RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
          ),
        ),
      ),
    );
  }
}
