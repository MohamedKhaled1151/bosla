abstract final class StorageKeys {
  // Authentication - Secure Storage
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String userId = 'user_id';
  static const String sessionId = 'session_id';

  // Onboarding
  static const String onboardingCompleted = 'onboarding_completed';

  static const String initialSetupCompleted = 'initial_setup_completed';

  // Preferences
  static const String themeMode = 'theme_mode';
  static const String languageCode = 'language_code';

  // Notifications
  static const String notificationsEnabled = 'notifications_enabled';

  static const String remindersEnabled = 'reminders_enabled';

  // Device
  static const String deviceId = 'device_id';

  // Synchronization
  static const String lastSyncAt = 'last_sync_at';

  // Focus Preferences
  static const String focusDuration = 'focus_duration';
  static const String breakDuration = 'break_duration';
  static const String authTokens = 'auth_tokens';
  static const String onboardingGoals = 'onboarding_goals';
}
