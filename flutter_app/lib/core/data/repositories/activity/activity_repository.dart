import '../../datasources/remote/activity/activity_api_service.dart';
import '../../models/activity/activity_model.dart';

class ActivityRepository {
  ActivityRepository(this._apiService);

  final ActivityApiService _apiService;

  Future<List<ActivityModel>> getActivities() {
    return _apiService.getActivities();
  }

  Future<void> createActivity(ActivityRequest request) {
    return _apiService.createActivity(request);
  }

  Future<void> updateActivity(String id, ActivityRequest request) {
    return _apiService.updateActivity(id, request);
  }

  Future<void> setArchived(String id, bool archived) {
    return _apiService.setArchived(id, archived);
  }
}
