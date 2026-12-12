import 'package:equatable/equatable.dart';

enum SetupStatus { initial, loading, success, failure }

class InitialSetupState extends Equatable {
  const InitialSetupState({
    this.currentStep = 0,
    this.status = SetupStatus.initial,
    this.firstName = '',
    this.lastName = '',
    this.productiveMinutes = 240,
    this.focusMinutes = 25,
    this.breakMinutes = 5,
    this.bufferMinutes = 30,
    this.energyPeriod = 'flexible',
    this.aiPlanningEnabled = true,
    this.autoAdaptationEnabled = false,
    this.notificationsEnabled = false,
    this.timezone = 'Africa/Cairo',
    this.errorMessage,
  });

  final int currentStep;
  final SetupStatus status;

  final String firstName;
  final String lastName;

  final int productiveMinutes;
  final int focusMinutes;
  final int breakMinutes;
  final int bufferMinutes;

  final String energyPeriod;

  final bool aiPlanningEnabled;
  final bool autoAdaptationEnabled;
  final bool notificationsEnabled;

  final String timezone;

  final String? errorMessage;

  static const int totalSteps = 3;

  bool get isLoading => status == SetupStatus.loading;

  bool get isLastStep => currentStep == totalSteps - 1;

  bool get isProfileValid =>
      firstName.trim().isNotEmpty &&
      lastName.trim().isNotEmpty &&
      firstName.trim().length <= 100 &&
      lastName.trim().length <= 100;

  InitialSetupState copyWith({
    int? currentStep,
    SetupStatus? status,
    String? firstName,
    String? lastName,
    int? productiveMinutes,
    int? focusMinutes,
    int? breakMinutes,
    int? bufferMinutes,
    String? energyPeriod,
    bool? aiPlanningEnabled,
    bool? autoAdaptationEnabled,
    bool? notificationsEnabled,
    String? timezone,
    String? errorMessage,
  }) {
    return InitialSetupState(
      currentStep: currentStep ?? this.currentStep,
      status: status ?? this.status,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      productiveMinutes: productiveMinutes ?? this.productiveMinutes,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      breakMinutes: breakMinutes ?? this.breakMinutes,
      bufferMinutes: bufferMinutes ?? this.bufferMinutes,
      energyPeriod: energyPeriod ?? this.energyPeriod,
      aiPlanningEnabled: aiPlanningEnabled ?? this.aiPlanningEnabled,
      autoAdaptationEnabled:
          autoAdaptationEnabled ?? this.autoAdaptationEnabled,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      timezone: timezone ?? this.timezone,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    currentStep,
    status,
    firstName,
    lastName,
    productiveMinutes,
    focusMinutes,
    breakMinutes,
    bufferMinutes,
    energyPeriod,
    aiPlanningEnabled,
    autoAdaptationEnabled,
    notificationsEnabled,
    timezone,
    errorMessage,
  ];
}
