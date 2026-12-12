import 'package:dio/dio.dart';

class DashboardApiService {
  DashboardApiService(this._dio);

  final Dio _dio;

  Future<Map<String, dynamic>> getDashboard() async {
    final response = await _dio.get<Map<String, dynamic>>('/dashboard/home');

    final data = response.data;

    if (data == null) {
      throw StateError('Empty dashboard response');
    }

    return data;
  }

  Future<Map<String, dynamic>> getProfile() async {
    final response = await _dio.get<Map<String, dynamic>>('/users/profile');

    final data = response.data;

    if (data == null) {
      throw StateError('Empty profile response');
    }

    return data;
  }
}
