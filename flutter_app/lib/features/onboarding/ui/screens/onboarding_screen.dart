import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/routing/route_guards.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';

import '../../logic/onboarding_cubit.dart';
import '../../logic/onboarding_state.dart';

import '../widgets/onboarding_page.dart';
import '../widgets/onboarding_navigation.dart';
import '../widgets/onboarding_goals.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();

    _pageController = PageController(
      initialPage: context.read<OnboardingCubit>().state.currentPage,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handleState(BuildContext context, OnboardingState state) {
    if (state.errorMessage != null) {
      AppSnackBar.error(context, state.errorMessage!);
    }

    if (state.isCompleted) {
      getIt<RouteGuards>().completeOnboarding();
      return;
    }

    if (_pageController.hasClients) {
      final currentPage = _pageController.page?.round();

      if (currentPage != state.currentPage) {
        _pageController.animateToPage(
          state.currentPage,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOut,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OnboardingCubit, OnboardingState>(
      listenWhen: (previous, current) {
        return previous.currentPage != current.currentPage ||
            previous.isCompleted != current.isCompleted ||
            previous.errorMessage != current.errorMessage;
      },

      listener: _handleState,

      builder: (context, state) {
        final cubit = context.read<OnboardingCubit>();

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) {
              cubit.previousPage();
            }
          },
          child: Scaffold(
            backgroundColor: const Color(0xFF111725),

            body: SafeArea(
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 8.h,
                    ),
                    child: Row(
                      children: [
                        if (!state.isFirstPage)
                          IconButton(
                            onPressed: state.isSaving
                                ? null
                                : cubit.previousPage,
                            icon: const Icon(
                              Icons.arrow_back_ios_new,
                              color: Colors.white70,
                              size: 18,
                            ),
                          ),

                        const Spacer(),

                        if (!state.isLastPage)
                          TextButton(
                            onPressed: cubit.skipIntroduction,
                            child: const Text(
                              'Skip',
                              style: TextStyle(color: Colors.white54),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Onboarding Pages
                  Expanded(
                    child: PageView(
                      controller: _pageController,

                      physics: const NeverScrollableScrollPhysics(),

                      children: const [
                        OnboardingPage(
                          title: 'Track your real time',
                          description:
                              'Understand where your hours '
                              'go with effortless, '
                              'AI-assisted tracking.',
                          illustration: AppAssets.onboardingTrackTime,
                          showTextFirst: true,
                        ),

                        OnboardingPage(
                          title: 'Understand your direction',
                          description:
                              'Productivity is not about '
                              'moving fast. It is about '
                              'moving in the right direction.',
                          illustration: AppAssets.onboardingDirection,
                        ),

                        OnboardingPage(
                          title: 'AI builds realistic plans',
                          description:
                              'Bosla analyzes your capacity '
                              'and creates realistic plans '
                              'based on your actual time.',
                          illustration: AppAssets.onboardingAIPlanning,
                        ),

                        OnboardingGoals(),
                      ],
                    ),
                  ),

                  // Bottom Navigation
                  if (state.isLastPage)
                    Padding(
                      padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 24.h),
                      child: PrimaryButton(
                        text: 'Continue',
                        isLoading: state.isSaving,
                        onPressed: state.canContinue
                            ? () => cubit.completeOnboarding()
                            : null,
                      ),
                    )
                  else
                    OnboardingNavigation(
                      currentPage: state.currentPage,
                      onContinue: cubit.nextPage,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
