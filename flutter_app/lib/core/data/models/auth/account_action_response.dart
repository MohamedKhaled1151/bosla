import 'package:json_annotation/json_annotation.dart';

part 'account_action_response.g.dart';

@JsonSerializable(createToJson: false)
class AccountActionResponse {
  const AccountActionResponse({required this.message});

  final String message;

  factory AccountActionResponse.fromJson(Map<String, dynamic> json) =>
      _$AccountActionResponseFromJson(json);
}
