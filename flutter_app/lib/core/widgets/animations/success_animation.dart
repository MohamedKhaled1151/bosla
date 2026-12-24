import 'package:flutter/material.dart';

import '../../themes/app_colors.dart';
import 'app_motion.dart';

class SuccessAnimation extends StatelessWidget {
  const SuccessAnimation({
    super.key,
    this.size = 112,
    this.icon = Icons.check_rounded,
    this.color = AppColors.success,
  });

  final double size;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),

      duration: AppMotion.duration(context, const Duration(milliseconds: 750)),

      curve: Curves.easeOutBack,

      builder: (context, value, child) {
        return Transform.scale(scale: value, child: child);
      },

      child: Container(
        width: size,
        height: size,

        decoration: BoxDecoration(
          shape: BoxShape.circle,

          color: color.withValues(alpha: 0.10),

          border: Border.all(color: color.withValues(alpha: 0.35), width: 2),

          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.18),
              blurRadius: 35,
              spreadRadius: 4,
            ),
          ],
        ),

        child: Icon(icon, color: color, size: size * 0.5),
      ),
    );
  }
}
