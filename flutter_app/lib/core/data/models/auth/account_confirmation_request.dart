import 'package:json_annotation/json_annotation.dart';

part 'account_confirmation_request.g.dart';

@JsonSerializable(createFactory: false)
class AccountConfirmationRequest {
  const AccountConfirmationRequest({required this.password});

  final String password;

  Map<String, dynamic> toJson() => _$AccountConfirmationRequestToJson(this);
}
