import 'exceptions.dart';
import 'failures.dart';
import 'error_handler.dart';

abstract final class ErrorMapper {
  static Failure map(Object error) {
    final exception = ErrorHandler.handle(error);

    return switch (exception) {
      NetworkException e => NetworkFailure(e.message),

      TimeoutException e => TimeoutFailure(e.message),

      UnauthorizedException e => UnauthorizedFailure(e.message),

      ForbiddenException e => ForbiddenFailure(e.message),

      NotFoundException e => NotFoundFailure(e.message),

      ValidationException e => ValidationFailure(
        e.message,
        statusCode: e.statusCode,
        errors: e.errors,
      ),

      CacheException e => CacheFailure(e.message),

      SessionExpiredException e => SessionExpiredFailure(e.message),

      RequestCancelledException e => RequestCancelledFailure(e.message),

      ServerException e => ServerFailure(
        e.message,
        statusCode: e.statusCode,
        code: e.code,
      ),

      _ => UnknownFailure(exception.message),
    };
  }
}
