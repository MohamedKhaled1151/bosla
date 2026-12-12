import 'package:dio/dio.dart';

import '../../../models/goal/goal_model.dart';
import '../../../models/goal/goal_request.dart';

class GoalApiService {
  GoalApiService(this._dio);

  final Dio _dio;

  static const _endpoint = '/goals';

  Future<List<GoalModel>> getGoals() async {
    final goals = <GoalModel>[];

    const limit = 100;
    var offset = 0;

    while (true) {
      final response = await _dio.get<List<dynamic>>(
        _endpoint,
        queryParameters: {'limit': limit, 'offset': offset},
      );

      final data = response.data;

      if (data == null) {
        throw StateError('Empty goals response');
      }

      goals.addAll(
        data.map(
          (item) => GoalModel.fromJson(Map<String, dynamic>.from(item as Map)),
        ),
      );

      if (data.length < limit) break;

      offset += data.length;
    }

    return goals;
  }

  Future<GoalModel> getGoal(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('$_endpoint/$id');

    return _parse(response.data);
  }

  Future<GoalModel> createGoal(GoalRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _endpoint,
      data: request.toJson(),
    );

    return _parse(response.data);
  }

  Future<GoalModel> updateGoal(String id, GoalRequest request) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '$_endpoint/$id',
      data: request.toJson(),
    );

    return _parse(response.data);
  }

  Future<GoalModel> updateStatus(String id, String status) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '$_endpoint/$id',
      data: {'status': status},
    );

    return _parse(response.data);
  }

  Future<void> deleteGoal(String id) async {
    await _dio.delete('$_endpoint/$id');
  }

  GoalModel _parse(Map<String, dynamic>? data) {
    if (data == null) {
      throw StateError('Empty goal response');
    }

    return GoalModel.fromJson(data);
  }
}
