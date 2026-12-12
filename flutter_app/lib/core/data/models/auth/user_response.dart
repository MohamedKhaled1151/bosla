import 'package:json_annotation/json_annotation.dart';

part 'user_response.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class UserResponse {
  const UserResponse({
    required this.id,
    required this.email,
    required this.status,
    required this.createdAt,
    this.emailVerifiedAt,
  });

  final String id;
  final String email;
  final String status;
  final DateTime createdAt;
  final DateTime? emailVerifiedAt;

  bool get isEmailVerified => emailVerifiedAt != null;

  factory UserResponse.fromJson(Map<String, dynamic> json) =>
      _$UserResponseFromJson(json);

  Map<String, dynamic> toJson() => _$UserResponseToJson(this);
}
