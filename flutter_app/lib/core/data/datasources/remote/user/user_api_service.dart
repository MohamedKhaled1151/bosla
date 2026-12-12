import 'package:dio/dio.dart';

import '../../../models/user/initial_setup_request.dart';

class UserApiService {
  UserApiService(this._dio);

  final Dio _dio;

  Future<void> completeSetup(InitialSetupRequest request) async {
    await _dio.post('/users/setup', data: request.toJson());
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
