import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/themes/app_colors.dart';

class SplashLogo extends StatelessWidget {
  const SplashLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final logoSize = 100.w.clamp(80.0, 135.0).toDouble();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: logoSize + 32,
          height: logoSize + 32,
          alignment: Alignment.center,

          decoration: BoxDecoration(
            shape: BoxShape.circle,

            gradient: RadialGradient(
              colors: [
                AppColors.primary.withValues(alpha: 0.15),
                Colors.transparent,
              ],
            ),

            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.18),
                blurRadius: 45,
                spreadRadius: 3,
              ),
            ],
          ),

          child: SvgPicture.asset(
            AppAssets.logo,
            width: logoSize,
            height: logoSize,
          ),
        ),

        SizedBox(height: 20.h),

        Text(
          AppConfig.appName.toUpperCase(),

          style: TextStyle(
            color: AppColors.darkTextPrimary,
            fontSize: 22.sp.clamp(20.0, 30.0).toDouble(),
            fontWeight: FontWeight.w600,
            letterSpacing: 8,
          ),
        ),

        SizedBox(height: 10.h),

        Text(
          AppConfig.appTagline.toUpperCase(),
          textAlign: TextAlign.center,

          style: TextStyle(
            color: AppColors.primaryLight,
            fontSize: 9.sp.clamp(9.0, 13.0).toDouble(),
            letterSpacing: 3,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
