import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/app_routes.dart';
import '../../core/themes/app_colors.dart';
import '../../core/themes/app_radius.dart';
import '../../core/themes/app_spacing.dart';
import '../../core/utils/extensions/context_extensions.dart';

import '../../core/widgets/animations/app_motion.dart';
import '../../core/widgets/cards/app_card.dart';
import '../../core/widgets/layout/app_header.dart';
import '../../core/widgets/layout/section_header.dart';

import '../dashboard/logic/dashboard_cubit.dart';
import '../dashboard/ui/screens/dashboard_screen.dart';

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
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),

          child: ListView(
            padding: AppSpacing.screenPadding,

            children: [
              FadeSlide(
                child: AppHeader(
                  title: context.l10n.more,
                  subtitle: context.l10n.appTagline,
                ),
              ),

              AppSpacing.vertical24,

          AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(
                Icons.work_outline_rounded,
                color: context.colorScheme.primary,
              ),
              title: Text(context.l10n.studioTitle),
              subtitle: Text(context.l10n.studioSubtitle),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(AppRoutes.studio),
            ),
          ),

          AppSpacing.vertical24,


              SectionHeader(title: isArabic ? 'حسابي' : 'My Account'),

              AppSpacing.vertical16,

              _MoreTile(
                icon: Icons.person_outline,
                color: AppColors.primaryLight,
                title: context.l10n.profile,
                route: AppRoutes.profile,
              ),

              _MoreTile(
                icon: Icons.settings_outlined,
                color: AppColors.primaryLight,
                title: context.l10n.settings,
                route: AppRoutes.settings,
              ),

              _MoreTile(
                icon: Icons.notifications_outlined,
                color: AppColors.warning,
                title: context.l10n.notifications,
                route: AppRoutes.notifications,
              ),

              AppSpacing.vertical24,

              SectionHeader(
                title: isArabic ? 'إدارة الوقت' : 'Time Management',
              ),

              AppSpacing.vertical16,

              _MoreTile(
                icon: Icons.timer_outlined,
                color: AppColors.primaryLight,
                title: context.l10n.focus,

                subtitle: isArabic
                    ? 'التركيز والمؤقت وسجل الجلسات'
                    : 'Focus, stopwatch and history',

                route: AppRoutes.startFocus,
              ),

              _MoreTile(
                icon: Icons.bolt_rounded,
                color: AppColors.warning,
                title: context.l10n.activities,
                route: AppRoutes.activities,
              ),

              _MoreTile(
                icon: Icons.folder_outlined,
                color: AppColors.aiLight,

                title: isArabic ? 'التصنيفات' : 'Categories',

                route: AppRoutes.categories,
              ),

              _MoreTile(
                icon: Icons.track_changes_rounded,
                color: AppColors.success,
                title: context.l10n.goals,
                route: AppRoutes.goals,
              ),

              AppSpacing.vertical24,

              SectionHeader(
                title: isArabic ? 'ذكاء بوصلة' : 'Bosla Intelligence',
              ),

              AppSpacing.vertical16,

              _MoreTile(
                icon: Icons.auto_awesome_rounded,
                color: AppColors.aiPrimary,

                title: isArabic ? 'التحليلات الذكية' : 'AI Insights',

                subtitle: isArabic
                    ? 'اكتشف أنماط استخدام وقتك'
                    : 'Understand your time patterns',

                route: AppRoutes.aiInsights,
              ),

              AppSpacing.vertical32,

              Text(
                'BOSLA',

                textAlign: TextAlign.center,

                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 5,
                ),
              ),

              AppSpacing.vertical8,

              Text(
                context.l10n.appTagline,

                textAlign: TextAlign.center,

                style: context.textTheme.bodySmall,
              ),

              AppSpacing.vertical24,
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.route,
    this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String route;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),

      child: AppCard(
        padding: EdgeInsets.zero,

        onTap: () => context.push(route),

        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 6,
          ),

          leading: Container(
            width: 44,
            height: 44,

            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),

              borderRadius: BorderRadius.circular(AppRadius.md),
            ),

            child: Icon(icon, color: color),
          ),

          title: Text(title, style: context.textTheme.titleMedium),

          subtitle: subtitle == null ? null : Text(subtitle!),

          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      ),
    );
  }
}