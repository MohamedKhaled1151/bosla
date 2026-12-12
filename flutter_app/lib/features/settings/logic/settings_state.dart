import 'package:equatable/equatable.dart';

import '../../../core/data/models/settings/settings_model.dart';

class SettingsState extends Equatable {
  const SettingsState({
    this.settings,
    this.profile = const {},
    this.account = const {},
    this.isLoading = true,
    this.isSaving = false,
    this.errorMessage,
  });

  final SettingsModel? settings;

  final Map<String, dynamic> profile;
  final Map<String, dynamic> account;

  final bool isLoading;
  final bool isSaving;

  final String? errorMessage;

  bool get isBusy => isLoading || isSaving;

  String get fullName {
    final name = [
      profile['first_name'] ?? '',
      profile['last_name'] ?? '',
    ].join(' ').trim();

    return name.isEmpty ? 'Bosla User' : name;
  }

  String get email => account['email'] as String? ?? '';

  SettingsState copyWith({
    SettingsModel? settings,
    Map<String, dynamic>? profile,
    Map<String, dynamic>? account,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SettingsState(
      settings: settings ?? this.settings,
      profile: profile ?? this.profile,
      account: account ?? this.account,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    settings,
    profile,
    account,
    isLoading,
    isSaving,
    errorMessage,
  ];
}
