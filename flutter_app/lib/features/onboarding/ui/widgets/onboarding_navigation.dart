import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/themes/app_colors.dart';

import 'onboarding_indicator.dart';

class OnboardingNavigation extends StatelessWidget {
  const OnboardingNavigation({
    super.key,
    required this.currentPage,
    required this.onContinue,
  });

  final int currentPage;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final isLastIntroPage = currentPage == 2;

    return Padding(
      padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 24.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OnboardingIndicator(currentPage: currentPage),

          SizedBox(height: 28.h),

          SizedBox(
            width: double.infinity,
            height: 56.h,
            child: ElevatedButton(
              onPressed: onContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: const StadiumBorder(),
              ),
              child: Text(isLastIntroPage ? 'Get Started →' : 'Continue'),
            ),
          ),
        ],
      ),
    );
  }
}
