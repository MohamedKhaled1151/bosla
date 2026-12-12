import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/cards/metric_card.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';
import '../../../../core/widgets/layout/app_header.dart';
import '../../../../core/widgets/layout/section_header.dart';
import '../../../../core/widgets/states/loading_state_widget.dart';
import '../../../../core/widgets/states/error_state_widget.dart';

import '../../logic/analytics_cubit.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  String _duration(int seconds) {
    final minutes = seconds ~/ 60;

    return '${minutes ~/ 60}h ${minutes % 60}m';
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AnalyticsCubit>();

    return SafeArea(
      child: BlocBuilder<AnalyticsCubit, AnalyticsState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const LoadingStateWidget();
          }

          if (state.error != null) {
            return ErrorStateWidget(message: state.error!, onRetry: cubit.load);
          }

          final entries = state.activityBreakdown.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          return RefreshIndicator(
            onRefresh: cubit.load,

            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),

              padding: AppSpacing.screenPadding,

              children: [
                AppHeader(
                  title: context.l10n.analytics,
                  subtitle: 'Understand your time.',
                ),

                AppSpacing.vertical24,

                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'today',
                      label: Text(context.l10n.today),
                    ),

                    const ButtonSegment(
                      value: 'weekly',
                      label: Text('Last 7 days'),
                    ),
                  ],

                  selected: {state.period},

                  onSelectionChanged: (values) {
                    cubit.setPeriod(values.first);
                  },
                ),

                AppSpacing.vertical24,

                MetricCard(
                  title: context.l10n.trackedTime,
                  value: _duration(state.trackedSeconds),
                  icon: Icons.timer_outlined,
                  subtitle: 'Completed sessions, excluding pauses',
                ),

                AppSpacing.vertical16,

                MetricCard(
                  title: context.l10n.sessions,
                  value: '${state.visibleSessions.length}',
                  icon: Icons.track_changes,
                  iconColor: AppColors.success,
                ),

                AppSpacing.vertical24,

                const SectionHeader(title: 'Overall Progress'),

                AppSpacing.vertical16,

                Row(
                  children: [
                    Expanded(
                      child: MetricCard(
                        title: 'Tasks completed',
                        value: '${state.completedTasks}',
                        icon: Icons.task_alt,
                      ),
                    ),

                    AppSpacing.horizontal12,

                    Expanded(
                      child: MetricCard(
                        title: 'Goals completed',
                        value: '${state.completedGoals}',
                        icon: Icons.flag_outlined,
                        iconColor: AppColors.aiPrimary,
                      ),
                    ),
                  ],
                ),

                AppSpacing.vertical24,

                const SectionHeader(title: 'Time Distribution'),

                AppSpacing.vertical16,

                AppCard(
                  child: entries.isEmpty
                      ? Text(context.l10n.noData)
                      : Column(
                          children: entries.map((entry) {
                            final progress = state.trackedSeconds == 0
                                ? 0.0
                                : entry.value / state.trackedSeconds;

                            return Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        state.activityName(entry.key),
                                      ),
                                    ),

                                    Text(_duration(entry.value)),
                                  ],
                                ),

                                AppSpacing.vertical8,

                                AppLinearProgress(progress: progress),

                                AppSpacing.vertical16,
                              ],
                            );
                          }).toList(),
                        ),
                ),

                AppSpacing.vertical24,

                PrimaryButton(
                  text: 'AI Insights',
                  icon: Icons.auto_awesome,
                  onPressed: () => context.push(AppRoutes.aiInsights),
                ),

                AppSpacing.vertical24,
              ],
            ),
          );
        },
      ),
    );
  }
}
