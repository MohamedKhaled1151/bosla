import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'STEP ${step + 1} OF $totalSteps',
          style: theme.textTheme.labelMedium?.copyWith(
            color: colors.primary,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
          ),
        ),

        SizedBox(height: 12.h),

        ClipRRect(
          borderRadius: BorderRadius.circular(20.r),
          child: LinearProgressIndicator(
            value: (step + 1) / totalSteps,
            minHeight: 5.h,
            backgroundColor: colors.primary.withValues(alpha: 0.12),
          ),
        ),

        SizedBox(height: 32.h),

        Container(
          height: 64.w,
          width: 64.w,
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Icon(icon, size: 32.sp, color: colors.primary),
        ),

        SizedBox(height: 24.h),

        Text(
          title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),

        SizedBox(height: 12.h),

        Text(
          description,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
            height: 1.5,
          ),
        ),

        SizedBox(height: 32.h),
      ],
    );
  }
}
