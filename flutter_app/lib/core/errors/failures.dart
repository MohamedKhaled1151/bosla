import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  const Failure(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  List<Object?> get props => [message, statusCode, code];
}

class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.statusCode, super.code});
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class TimeoutFailure extends Failure {
  const TimeoutFailure(super.message);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message) : super(statusCode: 401);
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure(super.message) : super(statusCode: 403);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message) : super(statusCode: 404);
}

class ValidationFailure extends Failure {
  const ValidationFailure(
    super.message, {
    super.statusCode,
    this.errors = const {},
  });

  final Map<String, List<String>> errors;

  @override
  List<Object?> get props => [...super.props, errors];
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

class SessionExpiredFailure extends Failure {
  const SessionExpiredFailure(super.message);
}

class RequestCancelledFailure extends Failure {
  const RequestCancelledFailure(super.message);
}

class UnknownFailure extends Failure {
  const UnknownFailure(super.message);
}
