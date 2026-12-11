abstract final class AppAssets {
  // Base Paths
  static const String _images = 'assets/images';
  static const String _icons = 'assets/icons';
  static const String _animations = 'assets/animations';

  // Branding
  static const String logo = '$_images/branding/bosla_logo.svg';

  static const String logoWhite = '$_images/branding/bosla_logo_white.svg';

  // Onboarding
  static const String onboardingDirection = '$_images/onboarding/direction.svg';

  static const String onboardingTrackTime =
      '$_images/onboarding/track_time.svg';

  static const String onboardingAIPlanning =
      '$_images/onboarding/ai_planning.svg';

  static const String onboardingGoals = '$_images/onboarding/goals.svg';

  // Authentication
  static const String googleIcon = '$_icons/general/google.svg';

  static const String appleIcon = '$_icons/general/apple.svg';

  // Empty States
  static const String emptyTasks = '$_images/empty_states/empty_tasks.svg';

  static const String emptyGoals = '$_images/empty_states/empty_goals.svg';

  static const String emptyActivities =
      '$_images/empty_states/empty_activities.svg';

  static const String emptyPlanner = '$_images/empty_states/empty_planner.svg';

  // Error States
  static const String networkError = '$_images/error_states/network_error.svg';

  static const String serverError = '$_images/error_states/server_error.svg';

  // Animations
  static const String loadingAnimation = '$_animations/loading.json';

  static const String successAnimation = '$_animations/success.json';

  static const String aiThinkingAnimation = '$_animations/ai_thinking.json';
}
