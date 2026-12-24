import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/animations/app_motion.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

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

  static const _arabicTitles = [
    'خلينا نتعرف عليك.',
    'اكتشف قدرتك اليومية.',
    'خلي بوصلة يناسبك.',
  ];

  static const _descriptions = [
    'Tell us a little about yourself to personalize your experience.',
    'We’ll build your plans around your real time and energy.',
    'Choose how Bosla should plan and support your day.',
  ];

  static const _arabicDescriptions = [
    'أخبرنا قليلًا عن نفسك لتخصيص تجربتك.',
    'هنبني خططك بناءً على وقتك وطاقتك الفعلية.',
    'اختار الطريقة المناسبة لتنظيم يومك.',
  ];

  static const _icons = [
    Icons.person_outline,
    Icons.psychology_outlined,
    Icons.tune_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocConsumer<InitialSetupCubit, InitialSetupState>(
      listenWhen: (previous, current) => previous.status != current.status,

      listener: (context, state) {
        if (state.status == SetupStatus.success) {
          AppMotion.success();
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

                      icon: const BackButtonIcon(),
                    ),
            ),

            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),

                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          key: ValueKey(state.currentStep),

                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),

                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,

                            children: [
                              SetupHeader(
                                step: state.currentStep,

                                totalSteps: InitialSetupState.totalSteps,

                                title: isArabic
                                    ? _arabicTitles[state.currentStep]
                                    : _titles[state.currentStep],

                                description: isArabic
                                    ? _arabicDescriptions[state.currentStep]
                                    : _descriptions[state.currentStep],

                                icon: _icons[state.currentStep],
                              ),

                              FadeSlide(
                                key: ValueKey('step-${state.currentStep}'),

                                child: switch (state.currentStep) {
                                  0 => const ProfileStep(),
                                  1 => const CapacityStep(),
                                  _ => const PreferencesStep(),
                                },
                              ),

                              if (state.errorMessage != null) ...[
                                AppSpacing.vertical24,

                                Container(
                                  padding: const EdgeInsets.all(16),

                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.error.withValues(
                                      alpha: 0.08,
                                    ),

                                    borderRadius: BorderRadius.circular(12),
                                  ),

                                  child: Text(
                                    state.errorMessage!,

                                    style: TextStyle(
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                ),
                              ],

                              AppSpacing.vertical24,
                            ],
                          ),
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),

                        child: PrimaryButton(
                          text: state.isLastStep
                              ? (isArabic
                                    ? 'ابدأ استخدام بوصلة'
                                    : 'Start using Bosla')
                              : context.l10n.continueText,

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
            ),
          ),
        );
      },
    );
  }
}
