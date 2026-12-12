import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/widgets/buttons/primary_button.dart';

import '../../logic/initial_setup_cubit.dart';
import '../../logic/initial_setup_state.dart';

import '../widgets/setup_header.dart';
import '../widgets/profile_step.dart';
import '../widgets/capacity_step.dart';
import '../widgets/preferences_step.dart';

class InitialSetupScreen extends StatelessWidget {
  const InitialSetupScreen({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  static const _titles = [
    'Let’s get to know you.',
    'Understand your capacity.',
    'Make Bosla yours.',
  ];

  static const _descriptions = [
    'Tell us a little about yourself to personalize your experience.',
    'We’ll build your plans around your real time and energy.',
    'Choose how Bosla should plan and support your day.',
  ];

  static const _icons = [
    Icons.person_outline,
    Icons.psychology_outlined,
    Icons.tune_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<InitialSetupCubit, InitialSetupState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == SetupStatus.success) {
          onCompleted();
        }
      },
      builder: (context, state) {
        final cubit = context.read<InitialSetupCubit>();
        final theme = Theme.of(context);

        final isDisabled =
            state.isLoading || state.status == SetupStatus.success;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && !isDisabled) {
              cubit.previousStep();
            }
          },
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: false,
              backgroundColor: Colors.transparent,
              leading: state.currentStep == 0
                  ? null
                  : IconButton(
                      onPressed: isDisabled ? null : cubit.previousStep,
                      icon: const Icon(Icons.arrow_back_ios_new),
                    ),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      key: ValueKey(state.currentStep),
                      padding: EdgeInsets.symmetric(
                        horizontal: 24.w,
                        vertical: 16.h,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SetupHeader(
                            step: state.currentStep,
                            totalSteps: InitialSetupState.totalSteps,
                            title: _titles[state.currentStep],
                            description: _descriptions[state.currentStep],
                            icon: _icons[state.currentStep],
                          ),

                          switch (state.currentStep) {
                            0 => const ProfileStep(),
                            1 => const CapacityStep(),
                            _ => const PreferencesStep(),
                          },

                          if (state.errorMessage != null) ...[
                            SizedBox(height: 20.h),

                            Container(
                              padding: EdgeInsets.all(16.w),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.error.withValues(
                                  alpha: 0.08,
                                ),
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                state.errorMessage!,
                                style: TextStyle(
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ),
                          ],

                          SizedBox(height: 24.h),
                        ],
                      ),
                    ),
                  ),

                  Padding(
                    padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 20.h),
                    child: PrimaryButton(
                      text: state.isLastStep ? 'Start using Bosla' : 'Continue',
                      isLoading: state.isLoading,
                      onPressed: isDisabled
                          ? null
                          : () {
                              FocusScope.of(context).unfocus();

                              if (state.isLastStep) {
                                cubit.completeSetup();
                              } else {
                                cubit.nextStep();
                              }
                            },
                    ),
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
