import '../config/app_config.dart';

abstract final class ApiConstants {
  static String get baseUrl => AppConfig.baseUrl;

  // Headers

  static const String contentType = 'Content-Type';
  static const String accept = 'Accept';
  static const String authorization = 'Authorization';

  static const String jsonContentType = 'application/json';

  static const String bearer = 'Bearer';

  // Request Options

  static const String requiresAuth = 'requires_auth';

  static const String skipTokenRefresh = 'skip_token_refresh';

  static const String retriedRequest = 'retried_request';

  // Status Codes

  static const int ok = 200;
  static const int created = 201;
  static const int noContent = 204;

  static const int badRequest = 400;
  static const int unauthorized = 401;
  static const int forbidden = 403;
  static const int notFound = 404;
  static const int conflict = 409;
  static const int validationError = 422;
  static const int tooManyRequests = 429;

  static const int internalServerError = 500;
  static const int serviceUnavailable = 503;
}
