import 'package:dio/dio.dart';

import '../../../models/activity/activity_model.dart';

class ActivityApiService {
  ActivityApiService(this._dio);

  final Dio _dio;

  static const _endpoint = '/activities';

  Future<List<ActivityModel>> getActivities() async {
    final activities = <ActivityModel>[];
    const limit = 100;
    var offset = 0;

    while (true) {
      final response = await _dio.get<List<dynamic>>(
        _endpoint,
        queryParameters: {'limit': limit, 'offset': offset},
      );

      final data = response.data;

      if (data == null) {
        throw StateError('Empty activities response');
      }

      activities.addAll(
        data.map(
          (item) =>
              ActivityModel.fromJson(Map<String, dynamic>.from(item as Map)),
        ),
      );

      if (data.length < limit) break;

      offset += data.length;
    }

    return activities;
  }

  Future<void> createActivity(ActivityRequest request) async {
    await _dio.post(_endpoint, data: request.toJson());
  }

  Future<void> updateActivity(String id, ActivityRequest request) async {
    await _dio.patch('$_endpoint/$id', data: request.toJson());
  }

  Future<void> setArchived(String id, bool archived) async {
    await _dio.patch('$_endpoint/$id', data: {'is_archived': archived});
  }
}
