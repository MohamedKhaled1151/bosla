import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_durations.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/localized_time_formatter.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/cards/metric_card.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';
import '../../../../core/widgets/layout/app_header.dart';
import '../../../../core/widgets/layout/auto_refresh_on_visible.dart';
import '../../../../core/widgets/layout/section_header.dart';
import '../../../../core/widgets/states/loading_state_widget.dart';
import '../../../../core/widgets/states/error_state_widget.dart';

import '../../logic/analytics_cubit.dart';

import '../widgets/weekly_activity_chart.dart';
import '../widgets/planning_metrics_cards.dart';
import '../widgets/analytics_share_button.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AnalyticsCubit>();

    final colors = context.colorScheme;

    final l10n = context.l10n;

    return AutoRefreshOnVisible(
      onRefresh: cubit.load,

      child: SafeArea(
        child: BlocBuilder<AnalyticsCubit, AnalyticsState>(
          builder: (context, state) {
            if (state.isLoading) {
              return const LoadingStateWidget();
            }

            if (state.error != null) {
              return ErrorStateWidget(
                message: l10n.somethingWentWrong,
                onRetry: cubit.load,
              );
            }

            final entries = state.activityBreakdown.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));

            return RefreshIndicator(
              onRefresh: cubit.load,

              child: ListView(
                padding: AppSpacing.screenPadding,

                physics: const AlwaysScrollableScrollPhysics(),

                children: [
                  AppHeader(
                    title: l10n.analytics,

                    subtitle: l10n.analyticsSubtitle,

                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        AnalyticsShareButton(analytics: state),

                        IconButton(
                          tooltip: l10n.retry,

                          onPressed: cubit.load,

                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                  ),

                  AppSpacing.vertical24,

                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'today', label: Text(l10n.today)),

                      ButtonSegment(
                        value: 'weekly',

                        label: Text(l10n.lastSevenDays),
                      ),
                    ],

                    selected: {state.period},

                    onSelectionChanged: (values) {
                      cubit.setPeriod(values.first);
                    },
                  ),

                  AppSpacing.vertical24,

                  AppCard(
                    backgroundColor: colors.primaryContainer,

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Icon(
                          Icons.timer_outlined,

                          color: colors.onPrimaryContainer,

                          size: 32,
                        ),

                        AppSpacing.vertical16,

                        Text(
                          l10n.trackedTime,

                          style: context.textTheme.titleMedium?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),

                        AppSpacing.vertical8,

                        AnimatedSwitcher(
                          duration: AppDurations.normal,

                          child: Text(
                            LocalizedTimeFormatter.duration(
                              context,
                              state.trackedSeconds,
                            ),

                            key: ValueKey(state.trackedSeconds),

                            style: context.textTheme.displaySmall?.copyWith(
                              color: colors.onPrimaryContainer,

                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                        AppSpacing.vertical12,

                        Text(
                          l10n.completedSessionDetails,

                          style: context.textTheme.bodySmall?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),

                  AppSpacing.vertical16,

                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          title: l10n.sessions,

                          value: LocalizedTimeFormatter.number(
                            context,
                            state.visibleSessions.length,
                          ),

                          icon: Icons.track_changes_rounded,
                        ),
                      ),

                      AppSpacing.horizontal12,

                      Expanded(
                        child: MetricCard(
                          title: l10n.dailyAverage,

                          value: LocalizedTimeFormatter.duration(
                            context,
                            state.averageDailySeconds,
                          ),

                          icon: Icons.equalizer_rounded,

                          iconColor: colors.tertiary,
                        ),
                      ),
                    ],
                  ),

                  AppSpacing.vertical24,

                  PlanningMetricsCards(analytics: state),

                  AppSpacing.vertical24,

                  SectionHeader(title: l10n.weeklyActivity),

                  AppSpacing.vertical12,

                  WeeklyActivityChart(values: state.weeklyBreakdown),

                  AppSpacing.vertical24,

                  SectionHeader(title: l10n.achievements),

                  AppSpacing.vertical12,

                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          title: l10n.tasksCompleted,

                          value: LocalizedTimeFormatter.number(
                            context,
                            state.completedTasks,
                          ),

                          icon: Icons.task_alt_rounded,
                        ),
                      ),

                      AppSpacing.horizontal12,

                      Expanded(
                        child: MetricCard(
                          title: l10n.goalsCompleted,

                          value: LocalizedTimeFormatter.number(
                            context,
                            state.completedGoals,
                          ),

                          icon: Icons.flag_outlined,

                          iconColor: colors.tertiary,
                        ),
                      ),
                    ],
                  ),

                  AppSpacing.vertical24,

                  if (state.topActivityName != null) ...[
                    AppCard(
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: colors.primaryContainer,

                            child: Icon(
                              Icons.bolt_rounded,

                              color: colors.onPrimaryContainer,
                            ),
                          ),

                          AppSpacing.horizontal16,

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                Text(
                                  l10n.topActivity,

                                  style: context.textTheme.bodySmall,
                                ),

                                AppSpacing.vertical4,

                                Text(
                                  state.topActivityName!,

                                  style: context.textTheme.titleMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    AppSpacing.vertical24,
                  ],

                  SectionHeader(title: l10n.timeDistribution),

                  AppSpacing.vertical12,

                  AppCard(
                    child: entries.isEmpty
                        ? Column(
                            children: [
                              Icon(
                                Icons.donut_small_rounded,
                                size: 48,

                                color: colors.onSurfaceVariant,
                              ),

                              AppSpacing.vertical16,

                              Text(l10n.noData),
                            ],
                          )
                        : Column(
                            children: entries.map((entry) {
                              final progress = state.trackedSeconds == 0
                                  ? 0.0
                                  : entry.value / state.trackedSeconds;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 16),

                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            state.activityName(entry.key),
                                          ),
                                        ),

                                        Text(
                                          LocalizedTimeFormatter.duration(
                                            context,
                                            entry.value,
                                          ),
                                        ),

                                        AppSpacing.horizontal8,

                                        Text(
                                          LocalizedTimeFormatter.percentage(
                                            context,
                                            progress,
                                          ),
                                        ),
                                      ],
                                    ),

                                    AppSpacing.vertical12,

                                    TweenAnimationBuilder<double>(
                                      tween: Tween<double>(
                                        begin: 0,
                                        end: progress,
                                      ),

                                      duration: AppDurations.slow,

                                      builder: (context, value, child) {
                                        return AppLinearProgress(
                                          progress: value,
                                          height: 8,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ),

                  AppSpacing.vertical24,

                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,

                          size: 32,

                          color: colors.tertiary,
                        ),

                        AppSpacing.vertical12,

                        Text(
                          l10n.aiInsightsTitle,

                          style: context.textTheme.titleLarge,
                        ),

                        AppSpacing.vertical8,

                        Text(
                          l10n.aiInsightsDescription,

                          style: context.textTheme.bodyMedium,
                        ),

                        AppSpacing.vertical24,

                        PrimaryButton(
                          text: l10n.exploreAiInsights,

                          icon: Icons.auto_awesome_rounded,

                          onPressed: () {
                            context.push(AppRoutes.aiInsights);
                          },
                        ),
                      ],
                    ),
                  ),

                  AppSpacing.vertical32,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}