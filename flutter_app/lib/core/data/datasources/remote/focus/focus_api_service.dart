import 'package:dio/dio.dart';

import '../../../models/focus/focus_start_request.dart';
import '../../../models/focus/manual_session_request.dart';

class FocusApiService {
  FocusApiService(this._dio);

  final Dio _dio;

  static const _endpoint = '/focus';

  // Active Session

  Future<Object?> getActiveSession() async {
    final response = await _dio.get<dynamic>('$_endpoint/active');

    return response.data;
  }

  // Session Recovery

  Future<Object?> recoverSession() async {
    final response = await _dio.get<dynamic>('$_endpoint/recovery');

    return response.data;
  }

  // Start Session

  Future<Object?> startSession(FocusStartRequest request) async {
    final response = await _dio.post<dynamic>(
      '$_endpoint/start',
      data: request.toJson(),
    );

    return response.data;
  }

  // Get Session

  Future<Object?> getSession(String sessionId) async {
    final response = await _dio.get<dynamic>('$_endpoint/sessions/$sessionId');

    return response.data;
  }

  // Pause Session

  Future<Object?> pauseSession(String sessionId, {String? reason}) async {
    final response = await _dio.post<dynamic>(
      '$_endpoint/sessions/$sessionId/pause',
      data: {'reason': reason},
    );

    return response.data;
  }

  // Resume Session

  Future<Object?> resumeSession(String sessionId) async {
    final response = await _dio.post<dynamic>(
      '$_endpoint/sessions/$sessionId/resume',
    );

    return response.data;
  }

  // End Session

  Future<Object?> endSession(String sessionId, {bool cancelled = false}) async {
    final response = await _dio.post<dynamic>(
      '$_endpoint/sessions/$sessionId/end',
      data: {'status': cancelled ? 'cancelled' : 'completed'},
    );

    return response.data;
  }

  // Session Duration

  Future<Object?> getDuration(String sessionId) async {
    final response = await _dio.get<dynamic>(
      '$_endpoint/sessions/$sessionId/duration',
    );

    return response.data;
  }

  // Session History

  Future<Object?> getSessions({int limit = 50, int offset = 0}) async {
    final response = await _dio.get<dynamic>(
      '$_endpoint/sessions',
      queryParameters: {'limit': limit, 'offset': offset},
    );

    return response.data;
  }

  // Session Pauses

  Future<Object?> getPauses(String sessionId) async {
    final response = await _dio.get<dynamic>(
      '$_endpoint/sessions/$sessionId/pauses',
    );

    return response.data;
  }

  // Manual Time Entry

  Future<Object?> createManualSession(ManualSessionRequest request) async {
    final response = await _dio.post<dynamic>(
      '$_endpoint/manual',
      data: request.toJson(),
    );

    return response.data;
  }

  // Presence Check

  Future<Object?> createPresenceCheck(
    String sessionId, {
    int timeoutSeconds = 60,
  }) async {
    final response = await _dio.post<dynamic>(
      '$_endpoint/sessions/$sessionId/presence',
      data: {'timeout_seconds': timeoutSeconds},
    );

    return response.data;
  }

  // List Presence Checks

  Future<Object?> getPresenceChecks(String sessionId) async {
    final response = await _dio.get<dynamic>(
      '$_endpoint/sessions/$sessionId/presence',
    );

    return response.data;
  }

  // Presence Tick

  Future<Object?> presenceTick(String sessionId) async {
    final response = await _dio.post<dynamic>(
      '$_endpoint/sessions/$sessionId/presence/tick',
    );

    return response.data;
  }

  // Respond To Presence Check

  Future<Object?> respondToPresence({
    required String sessionId,
    required String presenceId,
    required bool confirmed,
  }) async {
    final response = await _dio.post<dynamic>(
      '$_endpoint/sessions/$sessionId'
      '/presence/$presenceId/respond',
      data: {
        'status': confirmed ? 'confirmed' : 'denied',
        'response_platform': 'android',
      },
    );

    return response.data;
  }
}
