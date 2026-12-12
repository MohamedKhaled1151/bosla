import 'package:json_annotation/json_annotation.dart';

part 'profile_response.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class ProfileResponse {
  const ProfileResponse({
    required this.userId,
    required this.onboardingCompleted,
    this.firstName,
    this.lastName,
    this.avatarUrl,
    this.dateOfBirth,
  });

  final String userId;
  final bool onboardingCompleted;

  final String? firstName;
  final String? lastName;
  final String? avatarUrl;
  final String? dateOfBirth;

  String get fullName {
    return [
      firstName,
      lastName,
    ].whereType<String>().where((value) => value.isNotEmpty).join(' ');
  }

  factory ProfileResponse.fromJson(Map<String, dynamic> json) =>
      _$ProfileResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ProfileResponseToJson(this);
}
