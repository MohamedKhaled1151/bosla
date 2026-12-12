import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/data/models/onboarding/onboarding_goal.dart';
import '../../../../core/themes/app_colors.dart';

import '../../logic/onboarding_cubit.dart';
import '../../logic/onboarding_state.dart';

import 'goal_option_card.dart';

class OnboardingGoals extends StatelessWidget {
  const OnboardingGoals({super.key});

  static const _options = [
    (
      goal: OnboardingGoal.deepWork,
      title: 'Deep Work',
      icon: Icons.psychology_outlined,
    ),
    (
      goal: OnboardingGoal.study,
      title: 'Study',
      icon: Icons.menu_book_outlined,
    ),
    (
      goal: OnboardingGoal.exercise,
      title: 'Exercise',
      icon: Icons.fitness_center_outlined,
    ),
    (
      goal: OnboardingGoal.sideProjects,
      title: 'Side Projects',
      icon: Icons.rocket_launch_outlined,
    ),
    (
      goal: OnboardingGoal.workLifeBalance,
      title: 'Work-Life Balance',
      icon: Icons.balance_outlined,
    ),
    (
      goal: OnboardingGoal.personalGrowth,
      title: 'Personal Growth',
      icon: Icons.trending_up_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OnboardingCubit, OnboardingState>(
      builder: (context, state) {
        final cubit = context.read<OnboardingCubit>();

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
          child: Column(
            children: [
              Text(
                'What do you want to achieve?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 27.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),

              SizedBox(height: 12.h),

              Text(
                'Select all that apply to help us tailor '
                'your experience.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.darkTextSecondary,
                  fontSize: 14.sp,
                  height: 1.5,
                ),
              ),

              SizedBox(height: 36.h),

              ..._options.map((option) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 12.h),
                  child: GoalOptionCard(
                    title: option.title,
                    icon: option.icon,
                    isSelected: state.selectedGoals.contains(option.goal),
                    onTap: state.isSaving
                        ? null
                        : () => cubit.toggleGoal(option.goal),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
