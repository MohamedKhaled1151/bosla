import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/task/task_model.dart';
import '../../../../core/data/models/task/task_checklist_request.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/animations/app_motion.dart';

import '../../logic/tasks_cubit.dart';

import 'task_progress_ring.dart';

class TaskChecklist extends StatelessWidget {
  const TaskChecklist({
    super.key,
    required this.task,
    required this.isBusy,
  });

  final TaskModel task;
  final bool isBusy;

  Future<void> _toggleStep(
      BuildContext context,
      int index,
      bool value,
      ) async {
    final cubit = context.read<TasksCubit>();

    if (isBusy ||
        cubit.isClosed ||
        cubit.state.isSaving ||
        cubit.state.isLoading) {
      return;
    }

    final current = cubit.state.tasks
        .where((item) => item.id == task.id)
        .firstOrNull;

    if (current == null ||
        current.isCompleted ||
        current.isCancelled ||
        index < 0 ||
        index >= current.checklist.length) {
      return;
    }

    final steps = current.checklist
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    steps[index]['done'] = value;

    final success = await cubit.saveTask(
      id: current.id,

      request: TaskChecklistRequest(
        title: current.title,
        checklist: steps,
      ),
    );

    if (!context.mounted || cubit.isClosed) return;

    if (success && value) {
      AppMotion.success();
    }

    if (!success) {
      final isArabic =
          Localizations.localeOf(context).languageCode == 'ar';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'تعذر حفظ الخطوة، حاول مرة أخرى'
                : 'Unable to save this step. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final steps = task.checklist;

    if (steps.isEmpty) {
      return const SizedBox.shrink();
    }

    final completed = steps
        .where((item) => item['done'] == true)
        .length;

    final disabled =
        isBusy || task.isCompleted || task.isCancelled;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isArabic ? 'خطوات المهمة' : 'Checklist',

                  style: context.textTheme.titleMedium,
                ),
              ),

              Text(
                '$completed / ${steps.length}',

                style: context.textTheme.titleSmall?.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          AppSpacing.vertical24,

          TaskProgressRing(
            completed: completed,
            total: steps.length,
          ),

          AppSpacing.vertical24,

          for (final entry in steps.indexed) ...[
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,

              controlAffinity: ListTileControlAffinity.leading,

              activeColor: AppColors.success,

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),

              value: entry.$2['done'] == true,

              title: AnimatedDefaultTextStyle(
                duration: AppMotion.duration(context),

                style: (context.textTheme.bodyLarge ??
                    const TextStyle())
                    .copyWith(
                  decoration: entry.$2['done'] == true
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,

                  color: entry.$2['done'] == true
                      ? colors.onSurfaceVariant
                      : colors.onSurface,
                ),

                child: Text(
                  entry.$2['title']?.toString() ?? '',
                ),
              ),

              onChanged: disabled
                  ? null
                  : (value) {
                _toggleStep(
                  context,
                  entry.$1,
                  value ?? false,
                );
              },
            ),

            if (entry.$1 != steps.length - 1)
              Divider(
                height: 1,
                color: colors.outlineVariant,
              ),
          ],

          if (completed == steps.length) ...[
            AppSpacing.vertical16,

            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 20,
                ),

                AppSpacing.horizontal8,

                Expanded(
                  child: Text(
                    isArabic
                        ? 'أنجزت كل الخطوات!'
                        : 'All steps completed!',

                    style: context.textTheme.bodyMedium?.copyWith(
                      color: AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}