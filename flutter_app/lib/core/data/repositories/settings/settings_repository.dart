import '../../datasources/remote/settings/settings_api_service.dart';
import '../../models/settings/settings_model.dart';

class SettingsRepository {
  SettingsRepository(this._api);

  final SettingsApiService _api;

  Future<SettingsModel> getSettings() async {
    final result = await (
      _api.getPreferences(),
      _api.getPlanningPreferences(),
    ).wait;

    return SettingsModel.fromJson(result.$1, result.$2);
  }

  Future<SettingsModel> savePreferences(SettingsModel settings) async {
    final preferences = await _api.updatePreferences(
      settings.preferencesToJson(),
    );

    return SettingsModel.fromJson(preferences, settings.planningToJson());
  }

  Future<SettingsModel> savePlanningPreferences(SettingsModel settings) async {
    final planning = await _api.updatePlanningPreferences(
      settings.planningToJson(),
    );

    return SettingsModel.fromJson(settings.preferencesToJson(), planning);
  }

  Future<Map<String, dynamic>> getProfile() {
    return _api.getProfile();
  }

  Future<Map<String, dynamic>> getAccount() {
    return _api.getAccount();
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) {
    return _api.updateProfile(data);
  }

  Future<Object?> getNotifications() {
    return _api.getNotifications();
  }

  Future<void> markNotificationRead(String id) {
    return _api.markNotificationRead(id);
  }

  Future<void> markAllNotificationsRead() {
    return _api.markAllNotificationsRead();
  }

  Future<void> logoutAll() {
    return _api.logoutAll();
  }

  Future<void> deactivateAccount(String password) {
    return _api.deactivateAccount(password);
  }

  Future<void> deleteAccount(String password) {
    return _api.deleteAccount(password);
  }
}
