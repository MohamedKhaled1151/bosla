import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/main_navigation/ui/widgets/quick_actions_sheet.dart';
import '../utils/extensions/context_extensions.dart';
import '../widgets/animations/app_motion.dart';
import 'app_routes.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;
  static const tabs = [
    AppRoutes.dashboard,
    AppRoutes.planner,
    AppRoutes.startFocus,
    AppRoutes.tasks,
    AppRoutes.analytics,
  ];
  static const branches = [
    AppRoutes.dashboard,
    AppRoutes.planner,
    AppRoutes.tasks,
    AppRoutes.analytics,
  ];
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  bool opening = false;
  Future<void> open({String? path, bool account = false}) async {
    if (opening) return;
    opening = true;
    try {
      AppMotion.tap();
      final target =
          path ?? await QuickActionsSheet.show(context, account: account);
      if (mounted && target != null) await context.push<Object?>(target);
    } finally {
      opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.navigationShell;
    final l = context.l10n;
    final c = context.colorScheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final slots = MainShell.branches
        .map((path) => MainShell.tabs.indexOf(path))
        .toList();
    return Scaffold(
      appBar: shell.currentIndex == 0
          ? AppBar(
              automaticallyImplyLeading: false,
              centerTitle: false,
              title: Row(
                children: [
                  Icon(Icons.explore_outlined, color: c.primary),
                  const SizedBox(width: 8),
                  const Flexible(
                    child: Text(
                      'BOSLA',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: ar ? 'إجراءات سريعة' : 'Quick actions',
                  icon: Icon(Icons.add_circle_outline, color: c.primary),
                  onPressed: () => open(),
                ),
                IconButton(
                  tooltip: l.notifications,
                  icon: const Icon(Icons.notifications_none),
                  onPressed: () => open(path: AppRoutes.notifications),
                ),
                IconButton(
                  tooltip: l.profile,
                  icon: const Icon(Icons.account_circle_outlined),
                  onPressed: () => open(account: true),
                ),
              ],
            )
          : null,
      body: TickerMode(
        enabled: ModalRoute.isCurrentOf(context) ?? true,
        child: shell,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: slots[shell.currentIndex],
        animationDuration: AppMotion.duration(context),
        onDestinationSelected: (i) {
          if (opening) return;
          if (i == 2) {
            open(path: AppRoutes.startFocus);
            return;
          }
          AppMotion.tap();
          final b = slots.indexOf(i);
          shell.goBranch(b, initialLocation: b == shell.currentIndex);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: l.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_today_outlined),
            label: l.planner,
          ),
          NavigationDestination(
            icon: const Icon(Icons.timer_outlined),
            label: l.focus,
          ),
          NavigationDestination(
            icon: const Icon(Icons.check_circle_outline),
            label: l.tasks,
          ),
          NavigationDestination(
            icon: const Icon(Icons.insights_outlined),
            label: l.insights,
          ),
        ],
      ),
    );
  }
}
