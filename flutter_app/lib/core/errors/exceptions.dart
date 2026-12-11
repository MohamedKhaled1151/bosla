abstract class AppException implements Exception {
  const AppException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => '$runtimeType: $message';
}

class ServerException extends AppException {
  const ServerException(super.message, {super.statusCode, super.code});
}

class NetworkException extends AppException {
  const NetworkException(super.message);
}

class TimeoutException extends AppException {
  const TimeoutException(super.message);
}

class UnauthorizedException extends AppException {
  const UnauthorizedException(super.message) : super(statusCode: 401);
}

class ForbiddenException extends AppException {
  const ForbiddenException(super.message) : super(statusCode: 403);
}

class NotFoundException extends AppException {
  const NotFoundException(super.message) : super(statusCode: 404);
}

class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    super.statusCode,
    this.errors = const {},
  });

  final Map<String, List<String>> errors;
}

class CacheException extends AppException {
  const CacheException(super.message);
}

class SessionExpiredException extends AppException {
  const SessionExpiredException(super.message);
}

class RequestCancelledException extends AppException {
  const RequestCancelledException(super.message);
}

class UnknownException extends AppException {
  const UnknownException(super.message);
}
