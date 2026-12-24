import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/widgets/animations/app_motion.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/widgets/states/error_state_widget.dart';

import '../../logic/splash_cubit.dart';
import '../../logic/splash_state.dart';

import '../widgets/splash_logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,

      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.1,
            colors: [AppColors.darkSurface, AppColors.darkBackground],
          ),
        ),

        child: SafeArea(
          child: BlocBuilder<SplashCubit, SplashState>(
            builder: (context, state) {
              if (state is SplashFailure) {
                return ErrorStateWidget(
                  message: state.message,
                  onRetry: () {
                    context.read<SplashCubit>().initialize();
                  },
                );
              }

              return Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: 1),

                      duration: AppMotion.duration(
                        context,
                        const Duration(milliseconds: 1100),
                      ),

                      curve: Curves.easeOutCubic,

                      builder: (context, value, child) {
                        return Opacity(
                          opacity: value,

                          child: Transform.rotate(
                            angle: (1 - value) * -0.12,

                            child: Transform.scale(
                              scale: 0.88 + (value * 0.12),
                              child: child,
                            ),
                          ),
                        );
                      },

                      child: const SplashLogo(),
                    ),
                  ),

                  Positioned(
                    bottom: 48.h,
                    left: 0,
                    right: 0,

                    child: Center(
                      child: SizedBox(
                        width: 20.w,
                        height: 20.w,

                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryLight,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
