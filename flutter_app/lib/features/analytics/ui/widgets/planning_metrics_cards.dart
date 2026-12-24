import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/constants/app_durations.dart';
import '../../../../core/data/repositories/planner/planner_repository.dart';
import '../../../../core/data/repositories/settings/settings_repository.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/localized_time_formatter.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';

import '../../logic/analytics_cubit.dart';
import '../../logic/planning_metrics_cubit.dart';

class PlanningMetricsCards extends StatelessWidget {
  const PlanningMetricsCards({super.key, required this.analytics});

  final AnalyticsState analytics;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PlanningMetricsCubit(
        getIt<PlannerRepository>(),
        getIt<SettingsRepository>(),
      )..load(),

      child: BlocBuilder<PlanningMetricsCubit, PlanningMetricsState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const AppCard(child: LinearProgressIndicator());
          }

          return Column(
            children: [
              if (state.capacityError)
                _errorCard(context, context.l10n.capacityLoadError)
              else
                _capacityCard(context, state),

              AppSpacing.vertical16,

              if (state.planningError)
                _errorCard(context, context.l10n.planningLoadError)
              else
                _comparisonCard(context, state),
            ],
          );
        },
      ),
    );
  }

  Widget _errorCard(BuildContext context, String message) {
    return AppCard(
      child: Column(
        children: [
          Text(message),

          TextButton(
            onPressed: context.read<PlanningMetricsCubit>().load,

            child: Text(context.l10n.retry),
          ),
        ],
      ),
    );
  }

  Widget _capacityCard(BuildContext context, PlanningMetricsState state) {
    final colors = context.colorScheme;
    final l10n = context.l10n;

    final capacity = state.dailyCapacitySeconds;

    final actual = analytics.weeklyBreakdown[analytics.today] ?? 0;

    final ratio = capacity == 0 ? 0.0 : actual / capacity;

    final remaining = actual < capacity ? capacity - actual : 0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Icon(Icons.bolt_rounded, color: colors.primary),

              AppSpacing.horizontal12,

              Expanded(
                child: Text(
                  l10n.dailyCapacityTitle,
                  style: context.textTheme.titleLarge,
                ),
              ),
            ],
          ),

          AppSpacing.vertical16,

          Text(
            LocalizedTimeFormatter.duration(context, actual),
            style: context.textTheme.headlineMedium,
          ),

          AppSpacing.vertical4,

          Text(
            capacity > 0
                ? l10n.capacityTarget(
                    LocalizedTimeFormatter.duration(context, capacity),
                  )
                : l10n.noCapacityTarget,
          ),

          if (capacity > 0) ...[
            AppSpacing.vertical24,

            _animatedBar(progress: ratio, color: colors.primary),

            AppSpacing.vertical12,

            Text(
              l10n.capacityUsed(
                LocalizedTimeFormatter.percentage(context, ratio),
              ),

              style: context.textTheme.titleMedium,
            ),

            AppSpacing.vertical8,

            Text(
              actual > capacity
                  ? l10n.capacityExceeded(
                      LocalizedTimeFormatter.duration(
                        context,
                        actual - capacity,
                      ),
                    )
                  : l10n.capacityRemaining(
                      LocalizedTimeFormatter.duration(context, remaining),
                    ),

              style: context.textTheme.bodySmall,
            ),
          ] else ...[
            AppSpacing.vertical16,

            Text(l10n.configureCapacity),
          ],
        ],
      ),
    );
  }

  Widget _comparisonCard(BuildContext context, PlanningMetricsState state) {
    final colors = context.colorScheme;
    final l10n = context.l10n;

    final plans = state.availablePlans(analytics);

    if (plans.isEmpty) {
      return AppCard(
        child: Column(
          children: [
            Icon(
              Icons.calendar_month_outlined,
              color: colors.primary,
              size: 32,
            ),

            AppSpacing.vertical12,

            Text(l10n.plannedActualTitle, style: context.textTheme.titleMedium),

            AppSpacing.vertical8,

            Text(l10n.activatePlanComparison, textAlign: TextAlign.center),
          ],
        ),
      );
    }

    final plan = plans.firstWhere(
      (item) => item.id == state.selectedPlanId,
      orElse: () => plans.first,
    );

    final result = state.compare(plan, analytics);

    final planned = result.plannedSeconds;
    final actual = result.actualSeconds;

    final maximum = planned > actual ? planned : actual;

    final difference = LocalizedTimeFormatter.duration(
      context,
      result.difference.abs(),
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Icon(Icons.compare_arrows_rounded, color: colors.primary),

              AppSpacing.horizontal12,

              Expanded(
                child: Text(
                  l10n.plannedActualTitle,
                  style: context.textTheme.titleLarge,
                ),
              ),
            ],
          ),

          AppSpacing.vertical16,

          DropdownButtonFormField<String>(
            key: ValueKey(plan.id),

            initialValue: plan.id,

            isExpanded: true,

            decoration: InputDecoration(labelText: l10n.selectedPlanLabel),

            items: plans.map((item) {
              return DropdownMenuItem<String>(
                value: item.id,

                child: Text(item.title, overflow: TextOverflow.ellipsis),
              );
            }).toList(),

            onChanged: (id) {
              if (id == null) return;

              context.read<PlanningMetricsCubit>().selectPlan(id);
            },
          ),

          AppSpacing.vertical24,

          Text(l10n.plannedTimeLabel),

          AppSpacing.vertical4,

          Text(
            LocalizedTimeFormatter.duration(context, planned),

            style: context.textTheme.titleLarge,
          ),

          AppSpacing.vertical12,

          _animatedBar(
            progress: maximum == 0 ? 0 : planned / maximum,

            color: colors.secondary,
          ),

          AppSpacing.vertical24,

          Text(l10n.actualTimeLabel),

          AppSpacing.vertical4,

          Text(
            LocalizedTimeFormatter.duration(context, actual),

            style: context.textTheme.titleLarge,
          ),

          AppSpacing.vertical12,

          _animatedBar(
            progress: maximum == 0 ? 0 : actual / maximum,

            color: colors.primary,
          ),

          AppSpacing.vertical24,

          const Divider(),

          AppSpacing.vertical12,

          Text(
            result.difference == 0
                ? l10n.noTimeDifference
                : result.difference > 0
                ? l10n.moreThanPlanned(difference)
                : l10n.lessThanPlanned(difference),

            style: context.textTheme.titleMedium,
          ),

          AppSpacing.vertical8,

          Text(
            planned == 0
                ? l10n.noScheduledWork
                : l10n.percentageOfPlan(
                    LocalizedTimeFormatter.percentage(context, result.progress),
                  ),

            style: context.textTheme.bodySmall,
          ),

          AppSpacing.vertical8,

          Text(l10n.planningComparisonNote, style: context.textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _animatedBar({required double progress, required Color color}) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0).toDouble()),

      duration: AppDurations.slow,

      curve: Curves.easeOutCubic,

      builder: (context, value, _) {
        return AppLinearProgress(progress: value, color: color, height: 10);
      },
    );
  }
}
