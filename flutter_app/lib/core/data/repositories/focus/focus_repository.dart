import '../../datasources/remote/focus/focus_api_service.dart';

import '../../models/focus/focus_session_model.dart';
import '../../models/focus/focus_start_request.dart';
import '../../models/focus/manual_session_request.dart';
import '../../models/focus/presence_check_model.dart';

class FocusRepository {
  FocusRepository(this._apiService);

  final FocusApiService _apiService;

  Map<String, dynamic> _asMap(Object? data) {
    if (data is! Map) {
      throw const FormatException('Invalid focus response');
    }

    return Map<String, dynamic>.from(data);
  }

  List<T> _asList<T>(Object? data, T Function(Map<String, dynamic>) parser) {
    if (data is! List) {
      throw const FormatException('Invalid focus list response');
    }

    return data.map((item) => parser(_asMap(item))).toList();
  }

  Future<FocusSessionModel?> getActiveSession() async {
    final data = await _apiService.getActiveSession();

    if (data == null) return null;

    return FocusSessionModel.fromJson(_asMap(data));
  }

  Future<FocusSessionModel> getSession(String id) async {
    final data = await _apiService.getSession(id);

    return FocusSessionModel.fromJson(_asMap(data));
  }

  Future<FocusSessionModel> startSession(FocusStartRequest request) async {
    final data = await _apiService.startSession(request);

    return FocusSessionModel.fromJson(_asMap(data));
  }

  Future<FocusSessionModel> pauseSession(String id) async {
    final data = await _apiService.pauseSession(id);

    return FocusSessionModel.fromJson(_asMap(data));
  }

  Future<FocusSessionModel> resumeSession(String id) async {
    final data = await _apiService.resumeSession(id);

    return FocusSessionModel.fromJson(_asMap(data));
  }

  Future<FocusSessionModel> endSession(
    String id, {
    bool cancelled = false,
  }) async {
    final data = await _apiService.endSession(id, cancelled: cancelled);

    return FocusSessionModel.fromJson(_asMap(data));
  }

  Future<List<SessionPauseModel>> getPauses(String id) async {
    final data = await _apiService.getPauses(id);

    return _asList(data, SessionPauseModel.fromJson);
  }

  Future<List<FocusSessionModel>> getSessions({
    int limit = 50,
    int offset = 0,
  }) async {
    final data = await _apiService.getSessions(limit: limit, offset: offset);

    return _asList(data, FocusSessionModel.fromJson);
  }

  Future<void> createManualSession(ManualSessionRequest request) async {
    await _apiService.createManualSession(request);
  }

  Future<PresenceCheckModel> createPresenceCheck(String sessionId) async {
    final data = await _apiService.createPresenceCheck(sessionId);

    return PresenceCheckModel.fromJson(_asMap(data));
  }

  Future<List<PresenceCheckModel>> getPresenceChecks(String sessionId) async {
    final data = await _apiService.getPresenceChecks(sessionId);

    return _asList(data, PresenceCheckModel.fromJson);
  }

  Future<PresenceCheckModel> respondToPresence({
    required String sessionId,
    required String presenceId,
    required bool confirmed,
  }) async {
    final data = await _apiService.respondToPresence(
      sessionId: sessionId,
      presenceId: presenceId,
      confirmed: confirmed,
    );

    return PresenceCheckModel.fromJson(_asMap(data));
  }
}
