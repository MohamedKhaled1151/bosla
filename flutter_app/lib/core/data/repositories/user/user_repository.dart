import '../../datasources/remote/user/user_api_service.dart';
import '../../models/user/initial_setup_request.dart';

class UserRepository {
  UserRepository(this._apiService);

  final UserApiService _apiService;

  Future<void> completeSetup(InitialSetupRequest request) async {
    await _apiService.completeSetup(request);
  }

  Future<bool> isSetupCompleted() async {
    final profile = await _apiService.getProfile();

    return profile['onboarding_completed'] == true;
  }
}
