import 'package:flutter/material.dart';

import '../../../../core/data/models/planner/plan_model.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/buttons/primary_button.dart';

class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.plan,
    required this.progress,
    required this.plannedMinutes,
    required this.completedCount,
    required this.totalItems,
    required this.isBusy,
    required this.onEdit,
    required this.onDelete,
    required this.onStatusChanged,
  });

  final PlanModel plan;

  final double progress;

  final int plannedMinutes;

  final int completedCount;

  final int totalItems;

  final bool isBusy;

  final VoidCallback onEdit;

  final VoidCallback onDelete;

  final ValueChanged<String> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final ar =
        Localizations.localeOf(context).languageCode == 'ar';

    final colors = context.colorScheme;

    final period = switch (plan.planType) {
      'weekly' => ar ? 'خطة أسبوعية' : 'Weekly plan',
      'monthly' => ar ? 'خطة شهرية' : 'Monthly plan',
      'custom' => ar ? 'خطة مخصصة' : 'Custom plan',
      _ => ar ? 'خطة يومية' : 'Daily plan',
    };

    final status = switch (plan.status) {
      'active' => ar ? 'نشطة' : 'Active',
      'completed' => ar ? 'مكتملة' : 'Completed',
      'cancelled' => ar ? 'ملغاة' : 'Cancelled',
      _ => ar ? 'مسودة' : 'Draft',
    };

    final hours = plannedMinutes ~/ 60;

    final minutes = plannedMinutes % 60;

    final localizations = MaterialLocalizations.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,

                color: colors.primary,

                size: 30,
              ),

              AppSpacing.horizontal12,

              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [
                    Text(
                      plan.title,

                      style: context.textTheme.titleLarge,
                    ),

                    Text(
                      '$period • $status',

                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),

              PopupMenuButton<String>(
                enabled: !isBusy,

                onSelected: (action) {
                  if (action == 'edit') {
                    onEdit();
                    return;
                  }

                  if (action == 'delete') {
                    onDelete();
                    return;
                  }

                  onStatusChanged(action);
                },

                itemBuilder: (_) => [
                  if (plan.isDraft || plan.isActive)
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(context.l10n.edit),
                    ),

                  if (plan.isActive)
                    PopupMenuItem(
                      value: 'completed',

                      child: Text(
                        ar ? 'إنهاء الخطة' : 'Complete plan',
                      ),
                    ),

                  if (plan.isDraft || plan.isActive)
                    PopupMenuItem(
                      value: 'cancelled',

                      child: Text(
                        ar ? 'إلغاء الخطة' : 'Cancel plan',
                      ),
                    ),

                  PopupMenuItem(
                    value: 'delete',

                    child: Text(
                      context.l10n.delete,

                      style: TextStyle(
                        color: colors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          AppSpacing.vertical16,

          Text(
            '${localizations.formatMediumDate(plan.startDate)}'
                ' — '
                '${localizations.formatMediumDate(plan.endDate)}',

            style: context.textTheme.bodySmall,
          ),

          AppSpacing.vertical16,

          Row(
            children: [
              Expanded(
                child: Text(
                  ar ? 'تقدم الخطة' : 'Plan progress',
                ),
              ),

              Text(
                '${(progress * 100).round()}%',

                style: context.textTheme.titleMedium?.copyWith(
                  color: colors.primary,
                ),
              ),
            ],
          ),

          AppSpacing.vertical12,

          TweenAnimationBuilder<double>(
            tween: Tween(
              begin: 0.0,
              end: progress.clamp(0.0, 1.0).toDouble(),
            ),

            duration: const Duration(milliseconds: 350),

            builder: (context, value, child) {
              return LinearProgressIndicator(
                value: value,

                minHeight: 8,

                borderRadius: BorderRadius.circular(12),
              );
            },
          ),

          AppSpacing.vertical16,

          Text(
            ar
                ? '$hours ساعة و$minutes دقيقة'
                ' • $completedCount/$totalItems مكتملة'
                : '${hours}h ${minutes}m'
                ' • $completedCount/$totalItems completed',
          ),

          if (plan.isDraft) ...[
            AppSpacing.vertical16,

            PrimaryButton(
              text: ar ? 'تفعيل الخطة' : 'Activate plan',

              icon: Icons.check_circle_outline,

              onPressed: isBusy
                  ? null
                  : () => onStatusChanged('active'),
            ),
          ],
        ],
      ),
    );
  }
}