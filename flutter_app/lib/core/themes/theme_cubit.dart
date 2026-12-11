import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../storage/preferences_service.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._preferences)
    : super(_getInitialTheme(_preferences.themeMode));

  final PreferencesService _preferences;

  static ThemeMode _getInitialTheme(String value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  Future<void> changeTheme(ThemeMode mode) async {
    if (state == mode) {
      return;
    }

    final saved = await _preferences.setThemeMode(mode.name);

    if (saved && !isClosed) {
      emit(mode);
    }
  }

  Future<void> setDarkMode() {
    return changeTheme(ThemeMode.dark);
  }

  Future<void> setLightMode() {
    return changeTheme(ThemeMode.light);
  }

  Future<void> setSystemMode() {
    return changeTheme(ThemeMode.system);
  }
}
