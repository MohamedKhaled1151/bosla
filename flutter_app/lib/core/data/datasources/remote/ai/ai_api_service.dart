import 'package:dio/dio.dart';

import '../../../models/planner/plan_request.dart';

class AiApiService {
  AiApiService(this._dio);

  final Dio _dio;

  static const String _base = '/ai';

  final Options _longRequest = Options(
    receiveTimeout: const Duration(seconds: 120),
  );

  // Planning

  Future<Object?> generatePlan({
    required DateTime startDate,
    required String planType,
  }) async {
    final response = await _dio.post<dynamic>(
      '$_base/plans/generate',
      data: {
        'start_date': PlanRequest.formatDate(startDate),
        'plan_type': planType,
      },
      options: _longRequest,
    );

    return response.data;
  }

  // Insights

  Future<Object?> getInsights() async {
    final response = await _dio.get<dynamic>('$_base/insights');

    return response.data;
  }

  // Recommendations

  Future<Object?> getRecommendations() async {
    final response = await _dio.get<dynamic>('$_base/recommendations');

    return response.data;
  }

  Future<Object?> respondToRecommendation({
    required String recommendationId,
    required bool accepted,
  }) async {
    final response = await _dio.patch<dynamic>(
      '$_base/recommendations/$recommendationId',
      data: {'status': accepted ? 'accepted' : 'rejected'},
    );

    return response.data;
  }

  Future<Object?> applyRecommendation(String recommendationId) async {
    final response = await _dio.post<dynamic>(
      '$_base/recommendations/$recommendationId/apply',
    );

    return response.data;
  }

  // Behavior Analysis

  Future<Object?> analyzeBehavior({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final response = await _dio.post<dynamic>(
      '$_base/analysis/behavior',
      data: {
        'start_date': PlanRequest.formatDate(startDate),
        'end_date': PlanRequest.formatDate(endDate),
      },
      options: _longRequest,
    );

    return response.data;
  }

  Future<Object?> getAnalysisHistory() async {
    final response = await _dio.get<dynamic>('$_base/analysis/history');

    return response.data;
  }
}
