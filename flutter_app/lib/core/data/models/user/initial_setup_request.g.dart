// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'initial_setup_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

InitialSetupRequest _$InitialSetupRequestFromJson(Map<String, dynamic> json) =>
    InitialSetupRequest(
      profile: SetupProfile.fromJson(json['profile'] as Map<String, dynamic>),
      preferences: SetupPreferences.fromJson(
        json['preferences'] as Map<String, dynamic>,
      ),
      planningPreferences: SetupPlanningPreferences.fromJson(
        json['planning_preferences'] as Map<String, dynamic>,
      ),
    );

Map<String, dynamic> _$InitialSetupRequestToJson(
  InitialSetupRequest instance,
) => <String, dynamic>{
  'profile': instance.profile.toJson(),
  'preferences': instance.preferences.toJson(),
  'planning_preferences': instance.planningPreferences.toJson(),
};

SetupProfile _$SetupProfileFromJson(Map<String, dynamic> json) => SetupProfile(
  firstName: json['first_name'] as String,
  lastName: json['last_name'] as String,
);

Map<String, dynamic> _$SetupProfileToJson(SetupProfile instance) =>
    <String, dynamic>{
      'first_name': instance.firstName,
      'last_name': instance.lastName,
    };

SetupPreferences _$SetupPreferencesFromJson(Map<String, dynamic> json) =>
    SetupPreferences(
      language: json['language'] as String? ?? 'en',
      theme: json['theme'] as String? ?? 'system',
      timezone: json['timezone'] as String? ?? 'Africa/Cairo',
      notificationsEnabled: json['notifications_enabled'] as bool? ?? false,
      weekStartDay: (json['week_start_day'] as num?)?.toInt() ?? 6,
    );

Map<String, dynamic> _$SetupPreferencesToJson(SetupPreferences instance) =>
    <String, dynamic>{
      'language': instance.language,
      'theme': instance.theme,
      'timezone': instance.timezone,
      'notifications_enabled': instance.notificationsEnabled,
      'week_start_day': instance.weekStartDay,
    };

SetupPlanningPreferences _$SetupPlanningPreferencesFromJson(
  Map<String, dynamic> json,
) => SetupPlanningPreferences(
  preferredFocusMinutes:
      (json['preferred_focus_minutes'] as num?)?.toInt() ?? 25,
  preferredBreakMinutes:
      (json['preferred_break_minutes'] as num?)?.toInt() ?? 5,
  dailyProductiveMinutes:
      (json['daily_productive_minutes'] as num?)?.toInt() ?? 240,
  planningBufferMinutes:
      (json['planning_buffer_minutes'] as num?)?.toInt() ?? 30,
  preferredEnergyPeriod:
      json['preferred_energy_period'] as String? ?? 'flexible',
  aiPlanningEnabled: json['ai_planning_enabled'] as bool? ?? true,
  autoAdaptationEnabled: json['auto_adaptation_enabled'] as bool? ?? false,
);

Map<String, dynamic> _$SetupPlanningPreferencesToJson(
  SetupPlanningPreferences instance,
) => <String, dynamic>{
  'preferred_focus_minutes': instance.preferredFocusMinutes,
  'preferred_break_minutes': instance.preferredBreakMinutes,
  'daily_productive_minutes': instance.dailyProductiveMinutes,
  'planning_buffer_minutes': instance.planningBufferMinutes,
  'preferred_energy_period': instance.preferredEnergyPeriod,
  'ai_planning_enabled': instance.aiPlanningEnabled,
  'auto_adaptation_enabled': instance.autoAdaptationEnabled,
};
