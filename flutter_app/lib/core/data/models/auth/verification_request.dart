import 'package:json_annotation/json_annotation.dart';

part 'verification_request.g.dart';

@JsonSerializable(createFactory: false)
class VerificationRequest {
  const VerificationRequest({required this.email});

  final String email;

  Map<String, dynamic> toJson() => _$VerificationRequestToJson(this);
}
