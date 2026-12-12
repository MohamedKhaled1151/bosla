import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/config/app_config.dart';

class SplashLogo extends StatelessWidget {
  const SplashLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(AppAssets.logo, width: 100.w, height: 100.w),

        SizedBox(height: 20.h),

        Text(
          AppConfig.appName.toUpperCase(),
          style: TextStyle(
            color: const Color(0xFFA5B4CC),
            fontSize: 22.sp,
            fontWeight: FontWeight.w500,
            letterSpacing: 8,
          ),
        ),

        SizedBox(height: 10.h),

        Text(
          AppConfig.appTagline.toUpperCase(),
          style: TextStyle(
            color: const Color(0xFF60A5FA),
            fontSize: 9.sp,
            letterSpacing: 3,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
