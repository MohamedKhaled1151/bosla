import 'package:json_annotation/json_annotation.dart';

part 'initial_setup_request.g.dart';

@JsonSerializable(explicitToJson: true)
class InitialSetupRequest {
  const InitialSetupRequest({
    required this.profile,
    required this.preferences,
    required this.planningPreferences,
  });

  final SetupProfile profile;

  final SetupPreferences preferences;

  @JsonKey(name: 'planning_preferences')
  final SetupPlanningPreferences planningPreferences;

  factory InitialSetupRequest.fromJson(Map<String, dynamic> json) =>
      _$InitialSetupRequestFromJson(json);

  Map<String, dynamic> toJson() => _$InitialSetupRequestToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class SetupProfile {
  const SetupProfile({required this.firstName, required this.lastName});

  final String firstName;
  final String lastName;

  factory SetupProfile.fromJson(Map<String, dynamic> json) =>
      _$SetupProfileFromJson(json);

  Map<String, dynamic> toJson() => _$SetupProfileToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class SetupPreferences {
  const SetupPreferences({
    this.language = 'en',
    this.theme = 'system',
    this.timezone = 'Africa/Cairo',
    this.notificationsEnabled = false,
    this.weekStartDay = 6,
  });

  final String language;
  final String theme;
  final String timezone;
  final bool notificationsEnabled;
  final int weekStartDay;

  factory SetupPreferences.fromJson(Map<String, dynamic> json) =>
      _$SetupPreferencesFromJson(json);

  Map<String, dynamic> toJson() => _$SetupPreferencesToJson(this);
}

@JsonSerializable(fieldRename: FieldRename.snake)
class SetupPlanningPreferences {
  const SetupPlanningPreferences({
    this.preferredFocusMinutes = 25,
    this.preferredBreakMinutes = 5,
    this.dailyProductiveMinutes = 240,
    this.planningBufferMinutes = 30,
    this.preferredEnergyPeriod = 'flexible',
    this.aiPlanningEnabled = true,
    this.autoAdaptationEnabled = false,
  });

  final int preferredFocusMinutes;
  final int preferredBreakMinutes;
  final int dailyProductiveMinutes;
  final int planningBufferMinutes;
  final String preferredEnergyPeriod;
  final bool aiPlanningEnabled;
  final bool autoAdaptationEnabled;

  factory SetupPlanningPreferences.fromJson(Map<String, dynamic> json) =>
      _$SetupPlanningPreferencesFromJson(json);

  Map<String, dynamic> toJson() => _$SetupPlanningPreferencesToJson(this);
}
