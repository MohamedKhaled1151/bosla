import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class LoggingInterceptor extends Interceptor {
  static const String _startTimeKey = '_request_start_time';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_startTimeKey] = Stopwatch()..start();

    debugPrint('[API REQUEST] ${options.method}');

    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final stopwatch = response.requestOptions.extra.remove(_startTimeKey);

    final elapsed = stopwatch is Stopwatch ? stopwatch.elapsedMilliseconds : 0;

    debugPrint(
      '[API RESPONSE] '
      '${response.statusCode} - ${elapsed}ms',
    );

    handler.next(response);
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) {
    error.requestOptions.extra.remove(_startTimeKey);

    debugPrint(
      '[API ERROR] '
      '${error.response?.statusCode ?? "No status"} '
      '- ${error.type.name}',
    );

    handler.next(error);
  }
}
