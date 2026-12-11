import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../storage/preferences_service.dart';
import 'app_locales.dart';

class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(this._preferences)
    : super(
        AppLocales.isSupported(_preferences.languageCode)
            ? Locale(_preferences.languageCode)
            : AppLocales.defaultLocale,
      );

  final PreferencesService _preferences;

  Future<void> changeLanguage(String languageCode) async {
    if (!AppLocales.isSupported(languageCode)) {
      return;
    }

    if (state.languageCode == languageCode) {
      return;
    }

    final saved = await _preferences.setLanguage(languageCode);

    if (saved && !isClosed) {
      emit(Locale(languageCode));
    }
  }

  Future<void> setEnglish() {
    return changeLanguage('en');
  }

  Future<void> setArabic() {
    return changeLanguage('ar');
  }
}
