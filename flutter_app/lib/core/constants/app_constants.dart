abstract final class AppConstants {
  // Pagination
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;

  /// Authentication
  static const int minPasswordLength = 15;
  static const int maxPasswordLength = 128;
  static const int otpLength = 6;
  // Validation
  static const int maxNameLength = 100;
  static const int maxTitleLength = 200;
  static const int maxDescriptionLength = 1000;

  // Time
  static const int secondsPerMinute = 60;
  static const int minutesPerHour = 60;
  static const int hoursPerDay = 24;
  static const int daysPerWeek = 7;

  // Focus
  static const int defaultFocusMinutes = 25;
  static const int defaultBreakMinutes = 5;

  // Localization
  static const String defaultLanguage = 'en';
  static const String arabicLanguage = 'ar';

  // Formatting
  static const String defaultDateFormat = 'yyyy-MM-dd';
  static const String displayDateFormat = 'dd MMM yyyy';
  static const String displayTimeFormat = 'hh:mm a';
}
