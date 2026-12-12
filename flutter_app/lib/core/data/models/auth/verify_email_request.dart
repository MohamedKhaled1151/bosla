import 'package:json_annotation/json_annotation.dart';

part 'verify_email_request.g.dart';

@JsonSerializable(createFactory: false)
class VerifyEmailRequest {
  const VerifyEmailRequest({required this.email, required this.otp});

  final String email;
  final String otp;

  Map<String, dynamic> toJson() => _$VerifyEmailRequestToJson(this);
}
