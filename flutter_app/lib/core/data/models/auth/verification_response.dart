import 'package:json_annotation/json_annotation.dart';

part 'verification_response.g.dart';

@JsonSerializable(createToJson: false)
class VerificationResponse {
  const VerificationResponse({required this.message});

  final String message;

  factory VerificationResponse.fromJson(Map<String, dynamic> json) =>
      _$VerificationResponseFromJson(json);
}
