import 'package:flutter/material.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/themes/app_colors.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

abstract final class QuickActionsSheet {
  static Future<String?> show(BuildContext context, {bool account = false}) {
    final l = context.l10n;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final c = context.colorScheme;
    final items = account
        ? [
            (AppRoutes.profile, Icons.person_outline, l.profile, c.primary),
            (
              AppRoutes.settings,
              Icons.settings_outlined,
              l.settings,
              c.primary,
            ),
            (
              AppRoutes.notifications,
              Icons.notifications_none,
              l.notifications,
              c.primary,
            ),
            (
              AppRoutes.studio,
              Icons.work_outline,
              l.studioTitle,
              AppColors.success,
            ),
            (AppRoutes.activities, Icons.bolt, l.activities, c.primary),
            (AppRoutes.goals, Icons.flag_outlined, l.goals, AppColors.success),
            (
              AppRoutes.more,
              Icons.grid_view_outlined,
              l.more,
              c.onSurfaceVariant,
            ),
          ]
        : [
            (
              AppRoutes.startFocus,
              Icons.timer_outlined,
              l.startFocus,
              c.primary,
            ),
            (
              AppRoutes.createTask,
              Icons.add_task,
              ar ? 'إضافة مهمة' : 'Add task',
              c.primary,
            ),
            (
              AppRoutes.createActivity,
              Icons.layers_outlined,
              ar ? 'إضافة نشاط' : 'Add activity',
              AppColors.success,
            ),
            (
              AppRoutes.createGoal,
              Icons.flag_outlined,
              ar ? 'إنشاء هدف' : 'Create goal',
              AppColors.success,
            ),
            (
              AppRoutes.manualTimeEntry,
              Icons.history,
              ar ? 'تسجيل وقت يدوي' : 'Log time',
              c.onSurfaceVariant,
            ),
            (
              AppRoutes.aiPlanning,
              Icons.auto_awesome,
              ar ? 'التخطيط الذكي' : 'AI plan',
              AppColors.aiPrimary,
            ),
          ];
    return showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: c.surfaceContainer,
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  account
                      ? (ar ? 'حسابي' : 'My account')
                      : (ar ? 'إجراءات سريعة' : 'Quick actions'),
                  style: ctx.textTheme.titleLarge,
                ),
                trailing: CloseButton(onPressed: () => Navigator.pop(ctx)),
              ),
              for (final (path, icon, label, color) in items)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.12),
                    child: Icon(icon, color: color),
                  ),
                  title: Text(label),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(ctx, path),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
