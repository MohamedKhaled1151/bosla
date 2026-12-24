import '../../features/ai/ui/screens/ai_planning_screen.dart';
import '../../features/focus/ui/screens/manual_time_entry_screen.dart';
import '../../features/activities/ui/screens/activity_editor_screen.dart';
import '../../features/goals/ui/screens/goal_editor_screen.dart';
import '../../features/tasks/ui/screens/task_editor_screen.dart';
import '../../features/studio/logic/studio_cubit.dart';
import '../../features/studio/ui/screens/studio_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';
import 'route_guards.dart';
import 'main_shell.dart';

import '../di/injection.dart';
import '../data/models/focus/focus_launch_arguments.dart';

// Splash
import '../../features/splash/logic/splash_cubit.dart';
import '../../features/splash/ui/screens/splash_screen.dart';

// Onboarding
import '../../features/onboarding/logic/onboarding_cubit.dart';
import '../../features/onboarding/ui/screens/onboarding_screen.dart';

// Authentication
import '../../features/auth/logic/login/login_cubit.dart';
import '../../features/auth/ui/screens/login_screen.dart';

import '../../features/auth/logic/register/register_cubit.dart';
import '../../features/auth/ui/screens/register_screen.dart';

import '../../features/auth/logic/otp/otp_cubit.dart';
import '../../features/auth/ui/screens/otp_verification_screen.dart';

import '../../features/auth/logic/forgot_password/forgot_password_cubit.dart';
import '../../features/auth/ui/screens/forgot_password_screen.dart';

import '../../features/auth/logic/reset_password/reset_password_cubit.dart';
import '../../features/auth/ui/screens/reset_password_screen.dart';

// Initial Setup
import '../../features/initial_setup/logic/initial_setup_cubit.dart';
import '../../features/initial_setup/ui/screens/initial_setup_screen.dart';

// Dashboard
import '../../features/dashboard/logic/dashboard_cubit.dart';
import '../../features/main_navigation/main_navigation_screen.dart';

// Activities
import '../../features/activities/logic/activities_cubit.dart';
import '../../features/activities/ui/screens/activities_screen.dart';

// Categories
import '../../features/categories/logic/categories_cubit.dart';
import '../../features/categories/ui/screens/categories_screen.dart';

// Focus
import '../../features/focus/logic/focus_cubit.dart';
import '../../features/focus/ui/screens/start_focus_screen.dart';

// Tasks & Goals
import '../../features/tasks/logic/tasks_cubit.dart';
import '../../features/tasks/ui/screens/tasks_screen.dart';
import '../../features/goals/ui/screens/goals_screen.dart';

// Planner
import '../../features/planner/logic/planner_cubit.dart';
import '../../features/planner/ui/screens/planner_screen.dart';

// Settings & Profile
import '../../features/settings/logic/settings_cubit.dart';
import '../../features/settings/ui/screens/settings_screen.dart';
import '../../features/profile/ui/screens/profile_screen.dart';

// Notifications
import '../../features/notifications/logic/notifications_cubit.dart';
import '../../features/notifications/ui/screens/notifications_screen.dart';

// Analytics
import '../../features/analytics/logic/analytics_cubit.dart';
import '../../features/analytics/ui/screens/analytics_screen.dart';

// AI
import '../../features/ai/logic/ai_insights_cubit.dart';
import '../../features/ai/ui/screens/ai_insights_screen.dart';

abstract final class AppRouter {
  static GoRouter create(RouteGuards guards) {
    return GoRouter(
      initialLocation: AppRoutes.splash,

      refreshListenable: guards,

      redirect: (context, state) {
        return guards.redirect(state.uri.path);
      },

      routes: [
        GoRoute(
          path: AppRoutes.aiPlanning,
          builder: (_, state) => BlocProvider(
            create: (_) => getIt<PlannerCubit>()..initialize(),
            child: const AiPlanningScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.manualTimeEntry,
          builder: (_, state) => BlocProvider(
            create: (_) => getIt<FocusCubit>()..initialize(),
            child: const ManualTimeEntryScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.createActivity,
          builder: (_, state) => BlocProvider(
            create: (_) => getIt<ActivitiesCubit>()..loadActivities(),
            child: const ActivityEditorScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.createGoal,
          builder: (_, state) => BlocProvider(
            create: (_) => getIt<TasksCubit>()..initialize(),
            child: const GoalEditorScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.createTask,
          builder: (_, state) => BlocProvider(
            create: (_) => getIt<TasksCubit>()..initialize(),
            child: const TaskEditorScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.studio,
          builder: (context, state) => BlocProvider(
            create: (_) => getIt<StudioCubit>()..load(),
            child: const StudioScreen(),
          ),
        ),

        // STARTUP
        GoRoute(
          path: AppRoutes.splash,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<SplashCubit>()..initialize(),

            child: const SplashScreen(),
          ),
        ),

        GoRoute(
          path: AppRoutes.onboarding,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<OnboardingCubit>(),

            child: const OnboardingScreen(),
          ),
        ),

        // AUTHENTICATION
        GoRoute(
          path: AppRoutes.login,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<LoginCubit>(),

            child: const LoginScreen(),
          ),
        ),

        GoRoute(
          path: AppRoutes.register,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<RegisterCubit>(),

            child: const RegisterScreen(),
          ),
        ),

        GoRoute(
          path: AppRoutes.forgotPassword,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<ForgotPasswordCubit>(),

            child: const ForgotPasswordScreen(),
          ),
        ),

        GoRoute(
          path: AppRoutes.otpVerification,

          redirect: (context, state) {
            final email = state.extra;

            if (email is! String || email.trim().isEmpty) {
              return AppRoutes.login;
            }

            return null;
          },

          builder: (context, state) {
            final email = state.extra as String;

            return BlocProvider(
              create: (_) => getIt<OtpCubit>()..requestCode(email),

              child: OtpVerificationScreen(email: email),
            );
          },
        ),

        GoRoute(
          path: AppRoutes.resetPassword,

          redirect: (context, state) {
            final email = state.extra;

            if (email is! String || email.trim().isEmpty) {
              return AppRoutes.forgotPassword;
            }

            return null;
          },

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<ResetPasswordCubit>(),

            child: ResetPasswordScreen(email: state.extra as String),
          ),
        ),

        // INITIAL SETUP
        GoRoute(
          path: AppRoutes.initialSetup,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<InitialSetupCubit>(),

            child: InitialSetupScreen(
              onCompleted: () {
                guards.updateInitialSetup(true);
              },
            ),
          ),
        ),

        // These aliases lead to the setup flow.
        GoRoute(
          path: AppRoutes.capacitySetup,
          redirect: (context, state) => AppRoutes.initialSetup,
        ),

        GoRoute(
          path: AppRoutes.notificationPermissions,
          redirect: (context, state) => AppRoutes.initialSetup,
        ),

        // MAIN APPLICATION
        // Bosla standalone account
        GoRoute(
          path: AppRoutes.more,
          builder: (_, state) =>
              Scaffold(appBar: AppBar(), body: const MoreScreen()),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainShell(navigationShell: navigationShell);
          },

          branches: [
            // HOME
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.dashboard,

                  builder: (context, state) => BlocProvider(
                    create: (_) => getIt<DashboardCubit>()..loadDashboard(),

                    child: const MainNavigationScreen(),
                  ),
                ),
              ],
            ),

            // PLANNER
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.planner,

                  builder: (context, state) => BlocProvider(
                    create: (_) => getIt<PlannerCubit>()..initialize(),

                    child: const PlannerScreen(),
                  ),
                ),
              ],
            ),

            // TASKS
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.tasks,

                  builder: (context, state) => BlocProvider(
                    create: (_) => getIt<TasksCubit>()..initialize(),

                    child: const TasksScreen(),
                  ),
                ),
              ],
            ),

            // ANALYTICS
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.analytics,

                  builder: (context, state) => BlocProvider(
                    create: (_) => getIt<AnalyticsCubit>()..load(),

                    child: const AnalyticsScreen(),
                  ),
                ),
              ],
            ),

            // MORE
          ],
        ),

        // ACTIVITIES
        GoRoute(
          path: AppRoutes.activities,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<ActivitiesCubit>()..loadActivities(),

            child: const ActivitiesScreen(),
          ),
        ),

        // CATEGORIES
        GoRoute(
          path: AppRoutes.categories,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<CategoriesCubit>()..loadCategories(),

            child: const CategoriesScreen(),
          ),
        ),

        // FOCUS
        GoRoute(
          path: AppRoutes.startFocus,

          builder: (context, state) {
            final extra = state.extra;

            final arguments = extra is FocusLaunchArguments ? extra : null;

            return BlocProvider(
              create: (_) => getIt<FocusCubit>()..initialize(),

              child: StartFocusScreen(arguments: arguments),
            );
          },
        ),

        // GOALS
        GoRoute(
          path: AppRoutes.goals,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<TasksCubit>()..initialize(),

            child: const GoalsScreen(),
          ),
        ),

        // PROFILE
        GoRoute(
          path: AppRoutes.profile,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<SettingsCubit>()..initialize(),

            child: const ProfileScreen(),
          ),
        ),

        // SETTINGS
        GoRoute(
          path: AppRoutes.settings,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<SettingsCubit>()..initialize(),

            child: const SettingsScreen(),
          ),
        ),

        // NOTIFICATIONS
        GoRoute(
          path: AppRoutes.notifications,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<NotificationsCubit>()..load(),

            child: const NotificationsScreen(),
          ),
        ),

        // AI INSIGHTS
        GoRoute(
          path: AppRoutes.aiInsights,

          builder: (context, state) => BlocProvider(
            create: (_) => getIt<AiInsightsCubit>()..load(),

            child: const AiInsightsScreen(),
          ),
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
}
