import '../../datasources/remote/ai/ai_api_service.dart';

class AiRepository {
  AiRepository(this._apiService);

  final AiApiService _apiService;

  Future<Object?> generatePlan({
    required DateTime startDate,
    required String planType,
  }) {
    return _apiService.generatePlan(startDate: startDate, planType: planType);
  }

  Future<Object?> getInsights() {
    return _apiService.getInsights();
  }

  Future<Object?> getRecommendations() {
    return _apiService.getRecommendations();
  }

  Future<Object?> respondToRecommendation({
    required String recommendationId,
    required bool accepted,
  }) {
    return _apiService.respondToRecommendation(
      recommendationId: recommendationId,
      accepted: accepted,
    );
  }

  Future<Object?> applyRecommendation(String id) {
    return _apiService.applyRecommendation(id);
  }

  Future<Object?> analyzeBehavior({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _apiService.analyzeBehavior(startDate: startDate, endDate: endDate);
  }

  Future<Object?> getAnalysisHistory() {
    return _apiService.getAnalysisHistory();
  }
}
