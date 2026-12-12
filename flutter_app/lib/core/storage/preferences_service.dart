import 'package:shared_preferences/shared_preferences.dart';

import '../constants/storage_keys.dart';

class PreferencesService {
  PreferencesService(this._preferences);

  final SharedPreferences _preferences;

  // String

  String? getString(String key) {
    return _preferences.getString(key);
  }

  Future<bool> setString(String key, String value) {
    return _preferences.setString(key, value);
  }

  // Boolean

  bool? getBool(String key) {
    return _preferences.getBool(key);
  }

  Future<bool> setBool(String key, bool value) {
    return _preferences.setBool(key, value);
  }

  // Integer

  int? getInt(String key) {
    return _preferences.getInt(key);
  }

  Future<bool> setInt(String key, int value) {
    return _preferences.setInt(key, value);
  }

  // Double

  double? getDouble(String key) {
    return _preferences.getDouble(key);
  }

  Future<bool> setDouble(String key, double value) {
    return _preferences.setDouble(key, value);
  }

  // String List

  List<String>? getStringList(String key) {
    return _preferences.getStringList(key);
  }

  Future<bool> setStringList(String key, List<String> value) {
    return _preferences.setStringList(key, value);
  }

  // Onboarding

  bool get isOnboardingCompleted {
    return getBool(StorageKeys.onboardingCompleted) ?? false;
  }

  Future<bool> completeOnboarding() {
    return setBool(StorageKeys.onboardingCompleted, true);
  }

  // Language

  String get languageCode {
    return getString(StorageKeys.languageCode) ?? 'en';
  }

  Future<bool> setLanguage(String value) {
    return setString(StorageKeys.languageCode, value);
  }

  // Theme

  String get themeMode {
    return getString(StorageKeys.themeMode) ?? 'dark';
  }

  Future<bool> setThemeMode(String value) {
    return setString(StorageKeys.themeMode, value);
  }

  // Utilities

  bool containsKey(String key) {
    return _preferences.containsKey(key);
  }

  Future<bool> remove(String key) {
    return _preferences.remove(key);
  }

  List<String> get onboardingGoals {
    return getStringList(StorageKeys.onboardingGoals) ?? [];
  }

  Future<bool> saveOnboardingGoals(List<String> goals) {
    return setStringList(StorageKeys.onboardingGoals, goals);
  }
}
