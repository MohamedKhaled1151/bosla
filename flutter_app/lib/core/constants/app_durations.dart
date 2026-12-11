abstract final class AppDurations {
  // Animations
  static const Duration instant = Duration(milliseconds: 100);

  static const Duration fast = Duration(milliseconds: 200);

  static const Duration normal = Duration(milliseconds: 300);

  static const Duration slow = Duration(milliseconds: 500);

  // Screen Transitions
  static const Duration pageTransition = Duration(milliseconds: 300);

  // Search
  static const Duration searchDebounce = Duration(milliseconds: 500);

  // Feedback
  static const Duration snackBar = Duration(seconds: 3);

  static const Duration longSnackBar = Duration(seconds: 5);

  // Focus
  static const Duration timerTick = Duration(seconds: 1);

  // Data Refresh
  static const Duration refreshInterval = Duration(minutes: 5);
}
