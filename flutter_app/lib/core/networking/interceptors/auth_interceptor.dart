import 'package:dio/dio.dart';

import '../../storage/secure_storage_service.dart';
import '../api_constants.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._storage);

  final SecureStorageService _storage;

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
}
