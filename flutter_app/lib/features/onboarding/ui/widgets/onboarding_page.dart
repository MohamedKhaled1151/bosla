import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/widgets/animations/app_motion.dart';
import '../../../../core/themes/app_colors.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({
    super.key,
    required this.title,
    required this.description,
    required this.illustration,
    this.showTextFirst = false,
  });

  final String title;
  final String description;
  final String illustration;
  final bool showTextFirst;

  Widget _buildText(BuildContext context) {
    final theme = Theme.of(context);

    return FadeSlide(
      duration: const Duration(milliseconds: 500),

      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,

            style: theme.textTheme.headlineMedium?.copyWith(
              color: AppColors.white,
              fontSize: 27.sp.clamp(24.0, 36.0).toDouble(),
              fontWeight: FontWeight.w700,
            ),
          ),

          SizedBox(height: 16.h),

          Text(
            description,
            textAlign: TextAlign.center,

            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppColors.darkTextSecondary,
              fontSize: 15.sp.clamp(14.0, 20.0).toDouble(),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIllustration() {
    final size = 270.w.clamp(180.0, 300.0).toDouble();

    return FadeSlide(
      duration: const Duration(milliseconds: 650),
      offset: 18,

      child: Center(
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,

            gradient: RadialGradient(
              colors: [
                AppColors.primary.withValues(alpha: 0.14),
                Colors.transparent,
              ],
            ),
          ),

          child: SvgPicture.asset(
            illustration,
            width: size,
            height: size,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: 30.w.clamp(20.0, 40.0).toDouble(),
          ),

          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),

            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),

                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    if (showTextFirst) ...[
                      _buildText(context),
                      SizedBox(height: 36.h),
                      _buildIllustration(),
                    ] else ...[
                      _buildIllustration(),
                      SizedBox(height: 36.h),
                      _buildText(context),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
