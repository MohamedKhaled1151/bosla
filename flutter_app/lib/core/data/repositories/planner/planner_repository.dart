import '../../datasources/remote/planner/planner_api_service.dart';

import '../../models/planner/plan_model.dart';
import '../../models/planner/plan_item_model.dart';
import '../../models/planner/plan_request.dart';
import '../../models/planner/plan_item_request.dart';

class PlannerRepository {
  PlannerRepository(this._apiService);

  final PlannerApiService _apiService;

  Future<List<PlanModel>> getPlans() {
    return _apiService.getPlans();
  }

  Future<List<PlanItemModel>> getPlanItems() {
    return _apiService.getPlanItems();
  }

  Future<PlanModel> getPlan(String id) {
    return _apiService.getPlan(id);
  }

  Future<PlanModel> createPlan(PlanRequest request) {
    return _apiService.createPlan(request);
  }

  Future<PlanModel> updatePlan(String id, PlanRequest request) {
    return _apiService.updatePlan(id, request);
  }

  Future<PlanModel> updatePlanStatus(String id, String status) {
    return _apiService.updatePlanStatus(id, status);
  }

  Future<void> deletePlan(String id) {
    return _apiService.deletePlan(id);
  }

  Future<PlanItemModel> createPlanItem(PlanItemRequest request) {
    return _apiService.createPlanItem(request);
  }

  Future<PlanItemModel> updatePlanItem(String id, PlanItemRequest request) {
    return _apiService.updatePlanItem(id, request);
  }

  Future<PlanItemModel> updateItemStatus(String id, String status) {
    return _apiService.updateItemStatus(id, status);
  }

  Future<void> deletePlanItem(String id) {
    return _apiService.deletePlanItem(id);
  }

  Future<Object?> getTimeline(String planId) {
    return _apiService.getTimeline(planId);
  }

  Future<Object?> getCalendar({
    required DateTime start,
    required DateTime end,
  }) {
    return _apiService.getCalendar(start: start, end: end);
  }
}
