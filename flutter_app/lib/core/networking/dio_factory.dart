import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../storage/secure_storage_service.dart';

import 'api_constants.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/logging_interceptor.dart';

abstract final class DioFactory {
  static Dio create(SecureStorageService storage) {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        headers: {
          ApiConstants.accept: ApiConstants.jsonContentType,
          ApiConstants.contentType: ApiConstants.jsonContentType,
        },
        followRedirects: false,
      ),
    );

    dio.interceptors.add(AuthInterceptor(storage));

    if (kDebugMode && AppConfig.isDevelopment) {
      dio.interceptors.add(LoggingInterceptor());
    }

    return dio;
  }

  static Dio createPublicClient() {
    return Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        followRedirects: false,
        headers: {
          ApiConstants.accept: ApiConstants.jsonContentType,
          ApiConstants.contentType: ApiConstants.jsonContentType,
        },
      ),
    );
  }
}
