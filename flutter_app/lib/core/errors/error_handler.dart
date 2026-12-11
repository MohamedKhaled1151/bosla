import 'package:dio/dio.dart';

import 'exceptions.dart';

abstract final class ErrorHandler {
  static AppException handle(Object error) {
    if (error is AppException) {
      return error;
    }

    if (error is DioException) {
      return _handleDioException(error);
    }

    return const UnknownException('An unexpected error occurred.');
  }

  static AppException _handleDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const TimeoutException(
          'The request took too long. Please try again.',
        );

      case DioExceptionType.connectionError:
        return const NetworkException('Unable to connect to the server.');

      case DioExceptionType.badCertificate:
        return const NetworkException(
          'A secure connection could not be established.',
        );

      case DioExceptionType.badResponse:
        return _handleResponse(error.response);

      case DioExceptionType.cancel:
        return const RequestCancelledException('The request was cancelled.');

      case DioExceptionType.unknown:
        return const UnknownException(
          'Something went wrong. Please try again.',
        );
    }
  }

  static AppException _handleResponse(Response<dynamic>? response) {
    final statusCode = response?.statusCode;
    final data = response?.data;

    switch (statusCode) {
      case 400:
        return const ValidationException('Invalid request.', statusCode: 400);

      case 401:
        return const UnauthorizedException('Authentication is required.');

      case 403:
        return const ForbiddenException('You do not have permission.');

      case 404:
        return const NotFoundException('The requested resource was not found.');

      case 409:
        return const ServerException(
          'This operation conflicts with existing data.',
          statusCode: 409,
        );

      case 422:
        return ValidationException(
          'Please check the entered information.',
          statusCode: 422,
          errors: _extractValidationErrors(data),
        );

      case 429:
        return const ServerException(
          'Too many requests. Please try again later.',
          statusCode: 429,
        );

      default:
        return ServerException(
          'A server error occurred. Please try again.',
          statusCode: statusCode,
        );
    }
  }

  static Map<String, List<String>> _extractValidationErrors(dynamic data) {
    final errors = <String, List<String>>{};

    if (data is! Map) {
      return errors;
    }

    final detail = data['detail'];

    if (detail is List) {
      for (final item in detail) {
        if (item is Map) {
          final location = item['loc'];
          final message = item['msg'];

          if (location is List && location.isNotEmpty && message is String) {
            final field = location.last.toString();

            errors.putIfAbsent(field, () => []);
            errors[field]!.add(message);
          }
        }
      }
    }

    return errors;
  }
}
