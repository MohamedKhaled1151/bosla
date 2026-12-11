import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';
import 'route_guards.dart';
import 'main_shell.dart';

abstract final class AppRouter {
  static GoRouter create(RouteGuards guards) {
    return GoRouter(
      initialLocation: AppRoutes.splash,

      refreshListenable: guards,

      redirect: (context, state) {
        return guards.redirect(state.uri.path);
      },

      routes: [
        // Startup
        _route(AppRoutes.splash, 'Splash'),

        _route(AppRoutes.onboarding, 'Onboarding'),

        // Authentication
        _route(AppRoutes.login, 'Login'),

        _route(AppRoutes.register, 'Register'),

        _route(AppRoutes.forgotPassword, 'Forgot Password'),

        _route(AppRoutes.otpVerification, 'OTP Verification'),

        _route(AppRoutes.resetPassword, 'Reset Password'),

        // Initial Setup
        _route(AppRoutes.initialSetup, 'Initial Setup'),

        _route(AppRoutes.capacitySetup, 'Capacity Setup'),

        _route(AppRoutes.notificationPermissions, 'Notification Permissions'),

        // Main Navigation
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainShell(navigationShell: navigationShell);
          },

          branches: [
            StatefulShellBranch(
              routes: [_route(AppRoutes.dashboard, 'Dashboard')],
            ),

            StatefulShellBranch(routes: [_route(AppRoutes.planner, 'Planner')]),

            StatefulShellBranch(routes: [_route(AppRoutes.tasks, 'Tasks')]),

            StatefulShellBranch(
              routes: [_route(AppRoutes.analytics, 'Analytics')],
            ),

            StatefulShellBranch(routes: [_route(AppRoutes.more, 'More')]),
          ],
        ),
      ],

      errorBuilder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Page Not Found')),
          body: const Center(child: Text('The requested page is unavailable.')),
        );
      },
    );
  }

  static GoRoute _route(String path, String title) {
    return GoRoute(
      path: path,
      builder: (context, state) {
        return _PendingScreen(title: title);
      },
    );
  }
}

class _PendingScreen extends StatelessWidget {
  const _PendingScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          '$title — Coming Soon',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ),
    );
  }
}
