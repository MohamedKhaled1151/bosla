import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/constants/app_durations.dart';

class GoalOptionCard extends StatelessWidget {
  const GoalOptionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12.r),
          child: AnimatedContainer(
            duration: AppDurations.fast,
            padding: EdgeInsets.all(14.w),
            constraints: BoxConstraints(minHeight: 66.h),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.08)
                  : AppColors.darkSurface.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(
                color: isSelected
                    ? AppColors.primary
                    : AppColors.darkBorder.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38.w,
                  height: 38.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.darkSurfaceElevated,
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.darkTextSecondary,
                    size: 19.sp,
                  ),
                ),

                SizedBox(width: 14.w),

                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: AppColors.darkTextPrimary,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                if (isSelected)
                  Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.primaryLight,
                    size: 22.sp,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
