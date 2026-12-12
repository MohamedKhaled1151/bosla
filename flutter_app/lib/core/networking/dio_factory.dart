import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../services/auth_session_service.dart';
import '../storage/secure_storage_service.dart';

import 'api_constants.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/logging_interceptor.dart';

abstract final class DioFactory {
  static BaseOptions _baseOptions() {
    return BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      sendTimeout: AppConfig.sendTimeout,
      followRedirects: false,
      headers: {
        ApiConstants.accept: ApiConstants.jsonContentType,
        ApiConstants.contentType: ApiConstants.jsonContentType,
      },
    );
  }

  static Dio create(
    SecureStorageService storage,
    AuthSessionService sessionService,
  ) {
    final dio = Dio(_baseOptions());

    dio.interceptors.add(AuthInterceptor(storage, sessionService, dio));

    if (kDebugMode && AppConfig.isDevelopment) {
      dio.interceptors.add(LoggingInterceptor());
    }

    return dio;
  }

  static Dio createPublicClient() {
    return Dio(_baseOptions());
  }
}
