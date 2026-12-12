import 'package:equatable/equatable.dart';

enum OtpStatus { initial, sending, ready, verifying, verified, failure }

class OtpState extends Equatable {
  const OtpState({
    this.status = OtpStatus.initial,
    this.remainingSeconds = 0,
    this.errorMessage,
    this.codeRequested = false,
  });

  final OtpStatus status;
  final int remainingSeconds;
  final String? errorMessage;
  final bool codeRequested;

  bool get isBusy =>
      status == OtpStatus.sending || status == OtpStatus.verifying;

  bool get canResend =>
      remainingSeconds == 0 && !isBusy && status != OtpStatus.verified;

  OtpState copyWith({
    OtpStatus? status,
    int? remainingSeconds,
    String? errorMessage,
    bool? codeRequested,
  }) {
    return OtpState(
      status: status ?? this.status,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      errorMessage: errorMessage,
      codeRequested: codeRequested ?? this.codeRequested,
    );
  }

  @override
  List<Object?> get props => [
    status,
    remainingSeconds,
    errorMessage,
    codeRequested,
  ];
}
