import '../../datasources/remote/goal/goal_api_service.dart';
import '../../models/goal/goal_model.dart';
import '../../models/goal/goal_request.dart';

class GoalRepository {
  GoalRepository(this._apiService);

  final GoalApiService _apiService;

  Future<List<GoalModel>> getGoals() {
    return _apiService.getGoals();
  }

  Future<GoalModel> getGoal(String id) {
    return _apiService.getGoal(id);
  }

  Future<GoalModel> createGoal(GoalRequest request) {
    return _apiService.createGoal(request);
  }

  Future<GoalModel> updateGoal(String id, GoalRequest request) {
    return _apiService.updateGoal(id, request);
  }

  Future<GoalModel> updateStatus(String id, String status) {
    return _apiService.updateStatus(id, status);
  }

  Future<void> deleteGoal(String id) {
    return _apiService.deleteGoal(id);
  }
}
