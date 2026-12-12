import 'package:json_annotation/json_annotation.dart';

part 'password_action_response.g.dart';

@JsonSerializable(createToJson: false)
class PasswordActionResponse {
  const PasswordActionResponse({required this.message});

  final String message;

  factory PasswordActionResponse.fromJson(Map<String, dynamic> json) =>
      _$PasswordActionResponseFromJson(json);
}
