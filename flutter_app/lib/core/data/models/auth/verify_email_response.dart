import 'package:json_annotation/json_annotation.dart';

part 'verify_email_response.g.dart';

@JsonSerializable(createToJson: false)
class VerifyEmailResponse {
  const VerifyEmailResponse({required this.verified, required this.message});

  final bool verified;
  final String message;

  factory VerifyEmailResponse.fromJson(Map<String, dynamic> json) =>
      _$VerifyEmailResponseFromJson(json);
}
