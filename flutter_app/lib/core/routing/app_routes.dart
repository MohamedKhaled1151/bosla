abstract final class AppRoutes {
  static const String studio = '/studio';

  // Startup
  static const String splash = '/';
  static const String onboarding = '/onboarding';

  // Authentication
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String otpVerification = '/otp-verification';
  static const String resetPassword = '/reset-password';

  // Initial Setup
  static const String initialSetup = '/initial-setup';
  static const String capacitySetup = '/capacity-setup';
  static const String notificationPermissions = '/notification-permissions';

  // Main Navigation
  static const String dashboard = '/home';
  static const String planner = '/planner';
  static const String tasks = '/tasks';
  static const String analytics = '/analytics';
  static const String more = '/more';

  // Categories
  static const String categories = '/categories';

  // Activities
  static const String activities = '/activities';
  static const String createActivity = '/activities/create';
  static const String activityDetails = '/activities/:id';

  // Tasks
  static const String createTask = '/tasks/create';
  static const String taskDetails = '/tasks/:id';

  // Goals
  static const String goals = '/goals';
  static const String createGoal = '/goals/create';
  static const String goalDetails = '/goals/:id';

  // Focus
  static const String startFocus = '/focus/start';
  static const String activeFocus = '/focus/active';
  static const String focusComplete = '/focus/complete';

  // Sessions
  static const String sessions = '/sessions';
  static const String sessionDetails = '/sessions/:id';

  // Planner
  static const String dailyPlanner = '/planner/daily';
  static const String weeklyPlanner = '/planner/weekly';
  static const String calendar = '/calendar';

  // Artificial Intelligence
  static const String aiPlanning = '/ai/planning';
  static const String aiInsights = '/ai/insights';

  // Time Intelligence
  static const String timeTracking = '/time-tracking';
  static const String manualTimeEntry = '/time-tracking/manual';
  static const String presenceCheck = '/presence-check';
  static const String capacity = '/capacity';

  // User
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String settings = '/settings';
  static const String notifications = '/notifications';

  // Subscription
  static const String subscription = '/subscription';
  static const String checkout = '/subscription/checkout';

  // Additional Features
  static const String homeWidget = '/home-widget';
  static const String sharing = '/sharing';

  // Dynamic Route Helpers
  static String taskDetailsPath(String id) =>
      '/tasks/${Uri.encodeComponent(id)}';

  static String goalDetailsPath(String id) =>
      '/goals/${Uri.encodeComponent(id)}';

  static String activityDetailsPath(String id) =>
      '/activities/${Uri.encodeComponent(id)}';

  static String sessionDetailsPath(String id) =>
      '/sessions/${Uri.encodeComponent(id)}';
}
