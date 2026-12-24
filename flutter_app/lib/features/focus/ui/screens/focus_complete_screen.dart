import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/widgets/animations/app_motion.dart';
import '../../../../core/widgets/animations/success_animation.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';

import '../../logic/focus_cubit.dart';
import '../../logic/focus_state.dart';

import '../widgets/focus_timer.dart';

class FocusCompleteScreen extends StatelessWidget {
  const FocusCompleteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocBuilder<FocusCubit, FocusState>(
      builder: (context, state) {
        final session = state.completedSession;

        if (session == null) {
          return const SizedBox.shrink();
        }

        final target = session.targetDurationSeconds;

        final reachedTarget = target != null && state.elapsedSeconds >= target;

        final cancelled = session.isCancelled;

        final accent = cancelled
            ? theme.colorScheme.onSurfaceVariant
            : AppColors.success;

        return AppScaffold(
          appBar: AppBar(
            title: Text(isArabic ? 'ملخص الجلسة' : 'Session Summary'),
          ),

          body: ListView(
            children: [
              AppSpacing.vertical24,

              Center(
                child: SuccessAnimation(
                  color: accent,

                  icon: cancelled ? Icons.stop_rounded : Icons.check_rounded,
                ),
              ),

              AppSpacing.vertical24,

              FadeSlide(
                child: Column(
                  children: [
                    Text(
                      cancelled
                          ? (isArabic ? 'انتهت الجلسة' : 'Session ended')
                          : (isArabic
                                ? 'وقت استُثمر جيدًا'
                                : 'Time well spent.'),

                      textAlign: TextAlign.center,

                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    AppSpacing.vertical12,

                    Text(
                      state.activityName(session.activityId),

                      textAlign: TextAlign.center,

                      style: theme.textTheme.bodyMedium,
                    ),

                    AppSpacing.vertical8,

                    if (!cancelled)
                      Text(
                        isArabic
                            ? 'خطوة جديدة في الاتجاه الصحيح.'
                            : 'Another step in the right direction.',

                        textAlign: TextAlign.center,

                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),

              AppSpacing.vertical32,

              if (state.isBusy) const LinearProgressIndicator(),

              if (state.errorMessage != null) ...[
                Text(
                  state.errorMessage!,

                  style: TextStyle(color: theme.colorScheme.error),
                ),

                AppSpacing.vertical12,
              ],

              FadeSlide(
                duration: const Duration(milliseconds: 650),

                child: AppCard(
                  padding: const EdgeInsets.all(24),

                  child: Column(
                    children: [
                      Text(
                        isArabic ? 'الوقت المسجل' : 'Tracked Time',

                        style: theme.textTheme.bodyMedium,
                      ),

                      AppSpacing.vertical16,

                      Text(
                        formatFocusTime(state.elapsedSeconds),

                        textDirection: TextDirection.ltr,

                        style: theme.textTheme.displaySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const Divider(height: 36),

                      _SummaryRow(
                        title: isArabic ? 'وقت التوقف' : 'Paused Time',

                        value: formatFocusTime(state.pausedSeconds),
                      ),

                      if (target != null) ...[
                        AppSpacing.vertical16,

                        _SummaryRow(
                          title: isArabic ? 'هدف التركيز' : 'Focus Target',

                          value: reachedTarget
                              ? (isArabic ? 'تحقق' : 'Reached')
                              : (isArabic ? 'لم يتحقق' : 'Not reached'),

                          color: reachedTarget
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                      ],

                      AppSpacing.vertical16,

                      _SummaryRow(
                        title: isArabic ? 'الحالة' : 'Status',

                        value: cancelled
                            ? (isArabic ? 'ملغاة' : 'Cancelled')
                            : (isArabic ? 'مكتملة' : 'Completed'),

                        color: accent,
                      ),
                    ],
                  ),
                ),
              ),

              AppSpacing.vertical32,

              PrimaryButton(
                text: isArabic ? 'العودة للرئيسية' : 'Back to Home',

                icon: Icons.home_outlined,

                onPressed: state.isBusy
                    ? null
                    : () => Navigator.of(context).pop(),
              ),

              AppSpacing.vertical12,

              SecondaryButton(
                text: isArabic ? 'ابدأ جلسة أخرى' : 'Start Another Session',

                icon: Icons.refresh_rounded,

                onPressed: state.isBusy
                    ? null
                    : context.read<FocusCubit>().dismissSummary,
              ),

              AppSpacing.vertical24,
            ],
          ),
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.title, required this.value, this.color});

  final String title;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(child: Text(title, style: theme.textTheme.bodyMedium)),

        AppSpacing.horizontal12,

        Text(
          value,

          style: theme.textTheme.titleSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
