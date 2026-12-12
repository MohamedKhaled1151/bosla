import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/cards/metric_card.dart';
import '../../../../core/widgets/buttons/app_icon_button.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/layout/app_header.dart';
import '../../../../core/widgets/layout/section_header.dart';

import '../../../analytics/logic/analytics_cubit.dart';

import '../../logic/dashboard_cubit.dart';
import '../../logic/dashboard_state.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.onActivities,
    required this.onPlanner,
    required this.onTasks,
    required this.onFocus,
  });

  final VoidCallback onActivities;
  final VoidCallback onPlanner;
  final VoidCallback onTasks;
  final VoidCallback onFocus;

  Future<void> _refresh(BuildContext context) async {
    final dashboardCubit = context.read<DashboardCubit>();
    final analyticsCubit = context.read<AnalyticsCubit>();

    await Future.wait<void>([
      dashboardCubit.loadDashboard(),
      analyticsCubit.load(),
    ]);
  }

  Future<void> _openAndRefresh(BuildContext context, String route) async {
    await context.push(route);

    if (!context.mounted) return;

    await _refresh(context);
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;

    return '${minutes ~/ 60}h ${minutes % 60}m';
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<AnalyticsCubit>()..load(),

      child: Builder(
        builder: (context) {
          return BlocBuilder<DashboardCubit, DashboardState>(
            builder: (context, state) {
              return SafeArea(
                child: RefreshIndicator(
                  onRefresh: () => _refresh(context),

                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),

                    padding: AppSpacing.screenPadding,

                    children: [
                      AppHeader(
                        title: state.firstName.isEmpty
                            ? 'Welcome to Bosla'
                            : 'Hello, ${state.firstName}',

                        subtitle: context.l10n.appTagline,

                        trailing: AppIconButton(
                          icon: Icons.notifications_outlined,
                          tooltip: context.l10n.notifications,

                          onPressed: () =>
                              context.push(AppRoutes.notifications),
                        ),
                      ),

                      AppSpacing.vertical24,

                      if (state.isLoading) const LinearProgressIndicator(),

                      if (state.errorMessage != null) ...[
                        Text(
                          state.errorMessage!,
                          style: TextStyle(color: context.colorScheme.error),
                        ),

                        AppSpacing.vertical12,
                      ],

                      SectionHeader(
                        title: context.l10n.today,
                        actionText: context.l10n.insights,

                        onAction: () {
                          context.go(AppRoutes.analytics);
                        },
                      ),

                      AppSpacing.vertical16,

                      BlocBuilder<AnalyticsCubit, AnalyticsState>(
                        builder: (context, analytics) {
                          if (analytics.isLoading) {
                            return const AppCard(
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }

                          if (analytics.error != null) {
                            return AppCard(
                              child: Column(
                                children: [
                                  Text(analytics.error!),

                                  AppSpacing.vertical12,

                                  TextButton(
                                    onPressed: () => _refresh(context),

                                    child: Text(context.l10n.retry),
                                  ),
                                ],
                              ),
                            );
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,

                            children: [
                              MetricCard(
                                title: context.l10n.trackedTime,

                                value: _formatDuration(
                                  analytics.trackedSeconds,
                                ),

                                icon: Icons.timer_outlined,

                                subtitle:
                                    '${analytics.visibleSessions.length} completed sessions',
                              ),

                              AppSpacing.vertical24,

                              const SectionHeader(title: 'Overall Progress'),

                              AppSpacing.vertical16,

                              Row(
                                children: [
                                  Expanded(
                                    child: MetricCard(
                                      title: 'Tasks done',

                                      value: '${analytics.completedTasks}',

                                      icon: Icons.task_alt,
                                      iconColor: AppColors.success,
                                    ),
                                  ),

                                  AppSpacing.horizontal12,

                                  Expanded(
                                    child: MetricCard(
                                      title: 'Goals achieved',

                                      value: '${analytics.completedGoals}',

                                      icon: Icons.flag_outlined,
                                      iconColor: AppColors.aiPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),

                      AppSpacing.vertical24,

                      PrimaryButton(
                        text: context.l10n.startFocus,
                        icon: Icons.play_arrow_rounded,

                        onPressed: () =>
                            _openAndRefresh(context, AppRoutes.startFocus),
                      ),

                      AppSpacing.vertical24,

                      const SectionHeader(title: 'Quick Actions'),

                      AppSpacing.vertical16,

                      Row(
                        children: [
                          Expanded(
                            child: MetricCard(
                              title: context.l10n.activities,
                              value: 'Manage',
                              icon: Icons.bolt_outlined,

                              onTap: () => _openAndRefresh(
                                context,
                                AppRoutes.activities,
                              ),
                            ),
                          ),

                          AppSpacing.horizontal12,

                          Expanded(
                            child: MetricCard(
                              title: context.l10n.planner,
                              value: 'Plan',
                              icon: Icons.calendar_today_outlined,

                              onTap: onPlanner,
                            ),
                          ),
                        ],
                      ),

                      AppSpacing.vertical12,

                      Row(
                        children: [
                          Expanded(
                            child: MetricCard(
                              title: context.l10n.tasks,
                              value: 'Manage',
                              icon: Icons.task_alt,

                              onTap: onTasks,
                            ),
                          ),

                          AppSpacing.horizontal12,

                          Expanded(
                            child: MetricCard(
                              title: context.l10n.goals,
                              value: 'Progress',
                              icon: Icons.track_changes,

                              onTap: () =>
                                  _openAndRefresh(context, AppRoutes.goals),
                            ),
                          ),
                        ],
                      ),

                      AppSpacing.vertical24,

                      AppCard(
                        onTap: () =>
                            _openAndRefresh(context, AppRoutes.aiInsights),

                        child: Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              color: AppColors.aiPrimary,
                            ),

                            AppSpacing.horizontal16,

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,

                                children: [
                                  Text(
                                    'Bosla Intelligence',

                                    style: context.textTheme.titleMedium,
                                  ),

                                  AppSpacing.vertical8,

                                  Text(
                                    'Understand your habits '
                                    'and improve your plans.',

                                    style: context.textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),

                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),

                      AppSpacing.vertical24,
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
