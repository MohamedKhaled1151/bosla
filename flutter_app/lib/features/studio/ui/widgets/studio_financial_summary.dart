import 'package:flutter/material.dart';

import '../../../../core/data/models/studio/studio_project_model.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';

import '../../utils/studio_formatter.dart';

class StudioFinancialSummary extends StatelessWidget {
  const StudioFinancialSummary({super.key, required this.projects});

  final List<StudioProjectModel> projects;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final ar = Localizations.localeOf(context).languageCode == 'ar';

    final colors = context.colorScheme;

    final unique = {for (final project in projects) project.id: project};

    final grouped = <String, List<StudioProjectModel>>{};

    for (final project in unique.values) {
      grouped
          .putIfAbsent(project.currency, () => <StudioProjectModel>[])
          .add(project);
    }

    final totalSeconds = unique.values.fold<int>(
      0,
      (sum, project) => sum + project.trackedSeconds,
    );

    final activeProjects = unique.values
        .where((project) => !project.isArchived)
        .length;

    final currencies = grouped.keys.toList()..sort();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet_outlined,

                color: colors.primary,
              ),

              AppSpacing.horizontal12,

              Expanded(
                child: Text(
                  l10n.studioFinancialOverview,

                  style: context.textTheme.titleMedium,
                ),
              ),
            ],
          ),

          AppSpacing.vertical24,

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      l10n.studioTrackedTime,

                      style: context.textTheme.bodySmall,
                    ),

                    AppSpacing.vertical8,

                    FittedBox(
                      fit: BoxFit.scaleDown,

                      child: Text(
                        StudioFormatter.duration(context, totalSeconds),

                        style: context.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,

                          color: colors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              AppSpacing.horizontal16,

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      ar ? 'المشاريع النشطة' : 'Active projects',

                      style: context.textTheme.bodySmall,
                    ),

                    AppSpacing.vertical8,

                    Text(
                      '$activeProjects',

                      style: context.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (currencies.isEmpty) ...[
            AppSpacing.vertical24,

            Text(
              ar
                  ? 'أضف مشروعك الأول لمتابعة وقتك وأرباحك.'
                  : 'Add your first project to track time and earnings.',

              style: context.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],

          for (final currency in currencies) ...[
            AppSpacing.vertical16,

            const Divider(),

            AppSpacing.vertical16,

            _CurrencySummary(currency: currency, projects: grouped[currency]!),
          ],
        ],
      ),
    );
  }
}

class _CurrencySummary extends StatelessWidget {
  const _CurrencySummary({required this.currency, required this.projects});

  final String currency;

  final List<StudioProjectModel> projects;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final colors = context.colorScheme;

    final ar = Localizations.localeOf(context).languageCode == 'ar';

    final total = projects.fold<int>(
      0,
      (sum, project) => sum + project.totalMinor,
    );

    final received = projects.fold<int>(
      0,
      (sum, project) => sum + project.paidMinor,
    );

    final remaining = projects.fold<int>(
      0,
      (sum, project) => sum + project.remainingMinor,
    );

    final covered = projects.fold<int>(0, (sum, project) {
      if (project.totalMinor <= 0) return sum;

      return sum + project.paidMinor.clamp(0, project.totalMinor).toInt();
    });

    final progress = total <= 0
        ? 0.0
        : (covered / total).clamp(0.0, 1.0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.studioProjectValue,

                style: context.textTheme.bodyMedium,
              ),
            ),

            Text(
              currency,

              style: context.textTheme.labelLarge?.copyWith(
                color: colors.primary,
              ),
            ),
          ],
        ),

        AppSpacing.vertical8,

        FittedBox(
          fit: BoxFit.scaleDown,

          child: Text(
            StudioFormatter.money(context, total, currency),

            style: context.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        AppSpacing.vertical24,

        Row(
          children: [
            Expanded(
              child: Text(
                ar ? 'نسبة التحصيل' : 'Payment progress',

                style: context.textTheme.bodySmall,
              ),
            ),

            Text(
              '${(progress * 100).round()}%',

              style: context.textTheme.titleSmall?.copyWith(
                color: AppColors.success,
              ),
            ),
          ],
        ),

        AppSpacing.vertical8,

        AppLinearProgress(progress: progress, color: AppColors.success),

        AppSpacing.vertical16,

        _FinancialRow(
          title: l10n.studioReceived,

          amount: StudioFormatter.money(context, received, currency),

          icon: Icons.check_circle_outline_rounded,

          color: AppColors.success,
        ),

        AppSpacing.vertical12,

        _FinancialRow(
          title: l10n.studioRemaining,

          amount: StudioFormatter.money(context, remaining, currency),

          icon: Icons.schedule_rounded,

          color: remaining > 0 ? AppColors.warning : AppColors.success,
        ),
      ],
    );
  }
}

class _FinancialRow extends StatelessWidget {
  const _FinancialRow({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  final String title;
  final String amount;

  final IconData icon;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),

        AppSpacing.horizontal8,

        Expanded(child: Text(title, style: context.textTheme.bodyMedium)),

        AppSpacing.horizontal8,

        Flexible(
          child: Text(
            amount,

            textAlign: TextAlign.end,

            style: context.textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
