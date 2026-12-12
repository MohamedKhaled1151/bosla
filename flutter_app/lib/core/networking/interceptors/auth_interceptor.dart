import 'package:dio/dio.dart';

import '../../services/auth_session_service.dart';
import '../../storage/secure_storage_service.dart';

import '../api_constants.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._storage, this._sessionService, this._dio);

  final SecureStorageService _storage;
  final AuthSessionService _sessionService;
  final Dio _dio;

  static const String _retriedKey = 'auth_retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final requiresAuth = options.extra[ApiConstants.requiresAuth] != false;

    if (!requiresAuth) {
      options.headers.remove(ApiConstants.authorization);

      handler.next(options);
      return;
    }

    try {
      final token = await _storage.getAccessToken();

      if (token != null && token.isNotEmpty) {
        options.headers[ApiConstants.authorization] =
            '${ApiConstants.bearer} $token';
      } else {
        options.headers.remove(ApiConstants.authorization);
      }

      handler.next(options);
    } catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final request = err.requestOptions;

    final requiresAuth = request.extra[ApiConstants.requiresAuth] != false;

    final skipRefresh = request.extra[ApiConstants.skipTokenRefresh] == true;

    final alreadyRetried = request.extra[_retriedKey] == true;

    if (err.response?.statusCode != 401 ||
        !requiresAuth ||
        skipRefresh ||
        alreadyRetried) {
      handler.next(err);
      return;
    }

    try {
      var accessToken = await _storage.getAccessToken();

      final failedAuthorization = request.headers[ApiConstants.authorization];

      final currentAuthorization = '${ApiConstants.bearer} $accessToken';

      if (accessToken == null || failedAuthorization == currentAuthorization) {
        final tokens = await _sessionService.refreshSession();

        accessToken = tokens?.accessToken;
      }

      if (accessToken == null) {
        handler.next(err);
        return;
      }

      final retryRequest = request.copyWith(
        headers: {
          ...request.headers,
          ApiConstants.authorization: '${ApiConstants.bearer} $accessToken',
        },
        extra: {...request.extra, _retriedKey: true},
      );

      final response = await _dio.fetch<dynamic>(retryRequest);

      handler.resolve(response);
    } on DioException catch (error) {
      handler.next(error);
    } catch (error, stackTrace) {
      handler.next(
        DioException(
          requestOptions: request,
          error: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }
}
