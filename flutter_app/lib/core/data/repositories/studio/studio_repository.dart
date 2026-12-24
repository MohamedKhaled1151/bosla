import '../../datasources/remote/studio/studio_api_service.dart';

import '../../models/studio/studio_project_model.dart';
import '../../models/studio/studio_project_request.dart';

class StudioRepository {
  StudioRepository(this._apiService);

  final StudioApiService _apiService;

  Future<List<StudioProjectModel>> getProjects() {
    return _apiService.getProjects();
  }

  Future<StudioProjectModel> getProject(String id) {
    return _apiService.getProject(id);
  }

  Future<StudioProjectModel> createProject(StudioProjectRequest request) {
    return _apiService.createProject(request);
  }

  Future<StudioProjectModel> updatePayment({
    required String id,
    required int paidMinor,
  }) {
    return _apiService.updateProject(id, {'paid_minor': paidMinor});
  }

  Future<StudioProjectModel> updateDetails({
    required String id,
    required String name,
    required String clientName,
  }) {
    return _apiService.updateProject(id, {
      'name': name.trim(),
      'client_name': clientName.trim(),
    });
  }

  Future<StudioProjectModel> setArchived({
    required String id,
    required bool archived,
  }) {
    return _apiService.updateProject(id, {'is_archived': archived});
  }
}
