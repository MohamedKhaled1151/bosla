import 'package:dio/dio.dart';

class SettingsApiService {
  SettingsApiService(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> _get(String endpoint) async {
    final response = await _dio.get<Map<String, dynamic>>(endpoint);

    final data = response.data;

    if (data == null) {
      throw const FormatException('Empty settings response');
    }

    return data;
  }

  Future<Map<String, dynamic>> _patch(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      endpoint,
      data: data,
    );

    if (response.data == null) {
      throw const FormatException('Empty settings response');
    }

    return response.data!;
  }

  Future<Map<String, dynamic>> getProfile() {
    return _get('/users/profile');
  }

  Future<Map<String, dynamic>> getAccount() {
    return _get('/auth/me');
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) {
    return _patch('/users/profile', data);
  }

  Future<Map<String, dynamic>> getPreferences() {
    return _get('/users/preferences');
  }

  Future<Map<String, dynamic>> updatePreferences(Map<String, dynamic> data) {
    return _patch('/users/preferences', data);
  }

  Future<Map<String, dynamic>> getPlanningPreferences() {
    return _get('/users/planning-preferences');
  }

  Future<Map<String, dynamic>> updatePlanningPreferences(
    Map<String, dynamic> data,
  ) {
    return _patch('/users/planning-preferences', data);
  }

  Future<Object?> getNotifications() async {
    final response = await _dio.get<dynamic>(
      '/notifications',
      queryParameters: {'limit': 50, 'offset': 0},
    );

    return response.data;
  }

  Future<void> markNotificationRead(String id) async {
    await _dio.patch('/notifications/$id/read');
  }

  Future<void> markAllNotificationsRead() async {
    await _dio.patch('/notifications/read-all');
  }

  Future<void> logoutAll() async {
    await _dio.post('/auth/logout-all');
  }

  Future<void> deactivateAccount(String password) async {
    await _dio.post('/auth/account/deactivate', data: {'password': password});
  }

  Future<void> deleteAccount(String password) async {
    await _dio.post('/auth/account/delete', data: {'password': password});
  }
}
