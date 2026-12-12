import 'package:dio/dio.dart';

import '../../../models/task/task_model.dart';
import '../../../models/task/task_request.dart';

class TaskApiService {
  TaskApiService(this._dio);

  final Dio _dio;

  static const _endpoint = '/tasks';

  Future<List<TaskModel>> getTasks() async {
    final tasks = <TaskModel>[];

    const limit = 100;
    var offset = 0;

    while (true) {
      final response = await _dio.get<List<dynamic>>(
        _endpoint,
        queryParameters: {'limit': limit, 'offset': offset},
      );

      final data = response.data;

      if (data == null) {
        throw StateError('Empty tasks response');
      }

      tasks.addAll(
        data.map(
          (item) => TaskModel.fromJson(Map<String, dynamic>.from(item as Map)),
        ),
      );

      if (data.length < limit) break;

      offset += data.length;
    }

    return tasks;
  }

  Future<TaskModel> getTask(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('$_endpoint/$id');

    return _parse(response.data);
  }

  Future<TaskModel> createTask(TaskRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _endpoint,
      data: request.toJson(),
    );

    return _parse(response.data);
  }

  Future<TaskModel> updateTask(String id, TaskRequest request) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '$_endpoint/$id',
      data: request.toJson(),
    );

    return _parse(response.data);
  }

  Future<TaskModel> updateStatus(String id, String status) async {
    final response = await _dio.patch<Map<String, dynamic>>(
      '$_endpoint/$id',
      data: {'status': status},
    );

    return _parse(response.data);
  }

  Future<void> deleteTask(String id) async {
    await _dio.delete('$_endpoint/$id');
  }

  TaskModel _parse(Map<String, dynamic>? data) {
    if (data == null) {
      throw StateError('Empty task response');
    }

    return TaskModel.fromJson(data);
  }
}
