import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/layout/app_header.dart';
import '../../../../core/widgets/layout/section_header.dart';

import '../../../dashboard/logic/dashboard_cubit.dart';
import '../../../dashboard/ui/screens/dashboard_screen.dart';

class MainNavigationScreen extends StatelessWidget {
  const MainNavigationScreen({super.key});

  Future<void> _open(BuildContext context, String route) async {
    await context.push(route);

    if (!context.mounted) return;

    context.read<DashboardCubit>().loadDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return DashboardScreen(
      onActivities: () => _open(context, AppRoutes.activities),

      onPlanner: () => context.go(AppRoutes.planner),

      onTasks: () => context.go(AppRoutes.tasks),

      onFocus: () => _open(context, AppRoutes.startFocus),
    );
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: AppSpacing.screenPadding,

        children: [
          AppHeader(
            title: context.l10n.more,
            subtitle: context.l10n.appTagline,
          ),

          AppSpacing.vertical24,

          const SectionHeader(title: 'My Account'),

          AppSpacing.vertical16,

          _MoreTile(
            icon: Icons.person_outline,
            title: context.l10n.profile,
            route: AppRoutes.profile,
          ),

          AppSpacing.vertical12,

          _MoreTile(
            icon: Icons.settings_outlined,
            title: context.l10n.settings,
            route: AppRoutes.settings,
          ),

          AppSpacing.vertical12,

          _MoreTile(
            icon: Icons.notifications_outlined,
            title: context.l10n.notifications,
            route: AppRoutes.notifications,
          ),

          AppSpacing.vertical24,

          const SectionHeader(title: 'Time Management'),

          AppSpacing.vertical16,

          _MoreTile(
            icon: Icons.timer_outlined,
            title: context.l10n.focus,
            subtitle: 'Focus, stopwatch and history',
            route: AppRoutes.startFocus,
          ),

          AppSpacing.vertical12,

          _MoreTile(
            icon: Icons.bolt_outlined,
            title: context.l10n.activities,
            route: AppRoutes.activities,
          ),

          AppSpacing.vertical12,

          const _MoreTile(
            icon: Icons.folder_outlined,
            title: 'Categories',
            route: AppRoutes.categories,
          ),

          AppSpacing.vertical12,

          _MoreTile(
            icon: Icons.flag_outlined,
            title: context.l10n.goals,
            route: AppRoutes.goals,
          ),

          AppSpacing.vertical24,

          const SectionHeader(title: 'Bosla Intelligence'),

          AppSpacing.vertical16,

          const _MoreTile(
            icon: Icons.auto_awesome,
            title: 'AI Insights',
            route: AppRoutes.aiInsights,
          ),

          AppSpacing.vertical24,
        ],
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.icon,
    required this.title,
    required this.route,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String route;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,

      child: ListTile(
        leading: Icon(icon, color: context.colorScheme.primary),

        title: Text(title),

        subtitle: subtitle == null ? null : Text(subtitle!),

        trailing: const Icon(Icons.chevron_right),

        onTap: () => context.push(route),
      ),
    );
  }
}
