
import 'package:flutter/material.dart';

import '../../../../core/data/models/task/task_model.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/animations/app_motion.dart';
import '../../../../core/widgets/animations/success_animation.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';

class TaskCompletionSheet extends StatelessWidget {
  const TaskCompletionSheet({
    super.key,
    required this.task,
    this.goalName,
    this.goalProgress,
  });

  final TaskModel task;

  final String? goalName;
  final double? goalProgress;

  static Future<void> show(
      BuildContext context, {
        required TaskModel task,
        String? goalName,
        double? goalProgress,
      }) async {
    AppMotion.success();

    await showModalBottomSheet<void>(
      context: context,

      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,

      builder: (_) {
        return TaskCompletionSheet(
          task: task,
          goalName: goalName,
          goalProgress: goalProgress,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final completedSteps = task.checklist
        .where((step) => step['done'] == true)
        .length;

    return SafeArea(
      child: SingleChildScrollView(
        padding: AppSpacing.sectionPadding,

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const SuccessAnimation(
              color: AppColors.success,
              icon: Icons.check_rounded,
            ),

            AppSpacing.vertical24,

            Text(
              isArabic ? 'أنجزت المهمة!' : 'Task completed!',

              textAlign: TextAlign.center,

              style: context.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),

            AppSpacing.vertical8,

            Text(
              task.title,

              textAlign: TextAlign.center,

              style: context.textTheme.titleMedium,
            ),

            AppSpacing.vertical12,

            Text(
              isArabic
                  ? 'كل خطوة بتقربك من هدفك.'
                  : 'Every step brings you closer to your goal.',

              textAlign: TextAlign.center,

              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),

            if (task.checklist.isNotEmpty) ...[
              AppSpacing.vertical16,

              Text(
                isArabic
                    ? 'الخطوات المكتملة $completedSteps من ${task.checklist.length}'
                    : '$completedSteps of ${task.checklist.length} steps completed',

                style: context.textTheme.bodyMedium,
              ),
            ],

            if (goalName != null && goalProgress != null) ...[
              AppSpacing.vertical24,

              Row(
                children: [
                  Expanded(
                    child: Text(
                      goalName!,

                      style: context.textTheme.titleSmall,
                    ),
                  ),

                  Text(
                    '${(goalProgress! * 100).round()}%',

                    style: context.textTheme.titleSmall?.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),

              AppSpacing.vertical12,

              AppLinearProgress(
                progress: goalProgress!,
                color: AppColors.success,
              ),
            ],

            AppSpacing.vertical32,

            SizedBox(
              width: double.infinity,

              child: FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                },

                icon: const Icon(Icons.check_rounded),

                label: Text(
                  isArabic ? 'متابعة' : 'Continue',
                ),
              ),
            ),

            AppSpacing.vertical8,
          ],
        ),
      ),
    );
  }
}