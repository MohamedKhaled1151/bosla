import 'package:dio/dio.dart';

import '../../../models/planner/plan_model.dart';
import '../../../models/planner/plan_item_model.dart';
import '../../../models/planner/plan_request.dart';
import '../../../models/planner/plan_item_request.dart';

class PlannerApiService {
  PlannerApiService(this._dio);

  final Dio _dio;

  static const _plans = '/planner/plans';
  static const _items = '/planner/items';

  Map<String, dynamic> _map(Object? data) {
    if (data is! Map) {
      throw const FormatException('Invalid planner response');
    }

    return Map<String, dynamic>.from(data);
  }

  Future<List<T>> _getAll<T>(
    String endpoint,
    T Function(Map<String, dynamic>) parser,
  ) async {
    final results = <T>[];

    const limit = 100;
    var offset = 0;

    while (true) {
      final response = await _dio.get<dynamic>(
        endpoint,
        queryParameters: {'limit': limit, 'offset': offset},
      );

      final data = response.data;

      if (data is! List) {
        throw const FormatException('Expected a planner list response');
      }

      results.addAll(data.map((item) => parser(_map(item))));

      if (data.length < limit) break;

      offset += data.length;
    }

    return results;
  }

  Future<List<PlanModel>> getPlans() {
    return _getAll(_plans, PlanModel.fromJson);
  }

  Future<List<PlanItemModel>> getPlanItems() {
    return _getAll(_items, PlanItemModel.fromJson);
  }

  Future<PlanModel> getPlan(String id) async {
    final response = await _dio.get<dynamic>('$_plans/$id');

    return PlanModel.fromJson(_map(response.data));
  }

  Future<PlanModel> createPlan(PlanRequest request) async {
    final response = await _dio.post<dynamic>(_plans, data: request.toJson());

    return PlanModel.fromJson(_map(response.data));
  }

  Future<PlanModel> updatePlan(String id, PlanRequest request) async {
    final response = await _dio.patch<dynamic>(
      '$_plans/$id',
      data: request.toJson(),
    );

    return PlanModel.fromJson(_map(response.data));
  }

  Future<PlanModel> updatePlanStatus(String id, String status) async {
    final response = await _dio.patch<dynamic>(
      '$_plans/$id',
      data: {'status': status},
    );

    return PlanModel.fromJson(_map(response.data));
  }

  Future<void> deletePlan(String id) async {
    await _dio.delete('$_plans/$id');
  }

  Future<PlanItemModel> createPlanItem(PlanItemRequest request) async {
    final response = await _dio.post<dynamic>(_items, data: request.toJson());

    return PlanItemModel.fromJson(_map(response.data));
  }

  Future<PlanItemModel> updatePlanItem(
    String id,
    PlanItemRequest request,
  ) async {
    final response = await _dio.patch<dynamic>(
      '$_items/$id',
      data: request.toJson(includePlanId: false),
    );

    return PlanItemModel.fromJson(_map(response.data));
  }

  Future<PlanItemModel> updateItemStatus(String id, String status) async {
    final response = await _dio.patch<dynamic>(
      '$_items/$id',
      data: {'status': status},
    );

    return PlanItemModel.fromJson(_map(response.data));
  }

  Future<void> deletePlanItem(String id) async {
    await _dio.delete('$_items/$id');
  }

  Future<Object?> getTimeline(String planId) async {
    final response = await _dio.get<dynamic>('$_plans/$planId/timeline');

    return response.data;
  }

  Future<Object?> getCalendar({
    required DateTime start,
    required DateTime end,
  }) async {
    final response = await _dio.get<dynamic>(
      '/planner/calendar',
      queryParameters: {
        'start': start.toUtc().toIso8601String(),
        'end': end.toUtc().toIso8601String(),
      },
    );

    return response.data;
  }
}
