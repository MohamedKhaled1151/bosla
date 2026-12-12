import '../../datasources/remote/dashboard/dashboard_api_service.dart';

class DashboardRepository {
  DashboardRepository(this._apiService);

  final DashboardApiService _apiService;

  Future<Map<String, dynamic>> getDashboard() {
    return _apiService.getDashboard();
  }

  Future<Map<String, dynamic>> getProfile() {
    return _apiService.getProfile();
  }
}
