import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/widgets/animations/app_motion.dart';
import '../../../../core/themes/app_colors.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.explore_outlined,
  });

  final String title;
  final String description;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final iconContainerSize = 76.w.clamp(70.0, 95.0).toDouble();

    return FadeSlide(
      child: Column(
        children: [
          Container(
            width: iconContainerSize,
            height: iconContainerSize,

            decoration: BoxDecoration(
              shape: BoxShape.circle,

              gradient: RadialGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.18),
                  AppColors.primary.withValues(alpha: 0.04),
                ],
              ),

              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.25),
              ),

              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  blurRadius: 24,
                  spreadRadius: 2,
                ),
              ],
            ),

            child: Icon(
              icon,
              size: 36.sp.clamp(30.0, 45.0).toDouble(),
              color: colors.primary,
            ),
          ),

          SizedBox(height: 24.h),

          Text(
            title,
            textAlign: TextAlign.center,

            style: theme.textTheme.headlineMedium?.copyWith(
              fontSize: 28.sp.clamp(24.0, 36.0).toDouble(),
              fontWeight: FontWeight.w700,
            ),
          ),

          SizedBox(height: 12.h),

          Text(
            description,
            textAlign: TextAlign.center,

            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
