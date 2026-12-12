class SettingsModel {
  const SettingsModel({
    required this.language,
    required this.theme,
    required this.timezone,
    required this.notificationsEnabled,
    required this.weekStartDay,
    required this.preferredFocusMinutes,
    required this.preferredBreakMinutes,
    required this.dailyProductiveMinutes,
    required this.planningBufferMinutes,
    required this.preferredEnergyPeriod,
    required this.aiPlanningEnabled,
    required this.autoAdaptationEnabled,
  });

  final String language;
  final String theme;
  final String timezone;

  final bool notificationsEnabled;
  final int weekStartDay;

  final int preferredFocusMinutes;
  final int preferredBreakMinutes;
  final int dailyProductiveMinutes;
  final int planningBufferMinutes;

  final String preferredEnergyPeriod;

  final bool aiPlanningEnabled;
  final bool autoAdaptationEnabled;

  factory SettingsModel.fromJson(
    Map<String, dynamic> preferences,
    Map<String, dynamic> planning,
  ) {
    return SettingsModel(
      language: preferences['language'] as String,
      theme: preferences['theme'] as String,
      timezone: preferences['timezone'] as String,
      notificationsEnabled: preferences['notifications_enabled'] as bool,
      weekStartDay: preferences['week_start_day'] as int,

      preferredFocusMinutes: planning['preferred_focus_minutes'] as int,
      preferredBreakMinutes: planning['preferred_break_minutes'] as int,
      dailyProductiveMinutes: planning['daily_productive_minutes'] as int,
      planningBufferMinutes: planning['planning_buffer_minutes'] as int,
      preferredEnergyPeriod: planning['preferred_energy_period'] as String,
      aiPlanningEnabled: planning['ai_planning_enabled'] as bool,
      autoAdaptationEnabled: planning['auto_adaptation_enabled'] as bool,
    );
  }

  Map<String, dynamic> preferencesToJson() {
    return {
      'language': language,
      'theme': theme,
      'timezone': timezone,
      'notifications_enabled': notificationsEnabled,
      'week_start_day': weekStartDay,
    };
  }

  Map<String, dynamic> planningToJson() {
    return {
      'preferred_focus_minutes': preferredFocusMinutes,
      'preferred_break_minutes': preferredBreakMinutes,
      'daily_productive_minutes': dailyProductiveMinutes,
      'planning_buffer_minutes': planningBufferMinutes,
      'preferred_energy_period': preferredEnergyPeriod,
      'ai_planning_enabled': aiPlanningEnabled,
      'auto_adaptation_enabled': autoAdaptationEnabled,
    };
  }

  SettingsModel copyWith({
    String? language,
    String? theme,
    String? timezone,
    bool? notificationsEnabled,
    int? weekStartDay,
    int? preferredFocusMinutes,
    int? preferredBreakMinutes,
    int? dailyProductiveMinutes,
    int? planningBufferMinutes,
    String? preferredEnergyPeriod,
    bool? aiPlanningEnabled,
    bool? autoAdaptationEnabled,
  }) {
    return SettingsModel(
      language: language ?? this.language,
      theme: theme ?? this.theme,
      timezone: timezone ?? this.timezone,

      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,

      weekStartDay: weekStartDay ?? this.weekStartDay,

      preferredFocusMinutes:
          preferredFocusMinutes ?? this.preferredFocusMinutes,

      preferredBreakMinutes:
          preferredBreakMinutes ?? this.preferredBreakMinutes,

      dailyProductiveMinutes:
          dailyProductiveMinutes ?? this.dailyProductiveMinutes,

      planningBufferMinutes:
          planningBufferMinutes ?? this.planningBufferMinutes,

      preferredEnergyPeriod:
          preferredEnergyPeriod ?? this.preferredEnergyPeriod,

      aiPlanningEnabled: aiPlanningEnabled ?? this.aiPlanningEnabled,

      autoAdaptationEnabled:
          autoAdaptationEnabled ?? this.autoAdaptationEnabled,
    );
  }
}
