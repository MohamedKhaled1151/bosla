import 'package:flutter/material.dart';

abstract final class AppLocales {
  static const Locale english = Locale('en');

  static const Locale arabic = Locale('ar');

  static const Locale defaultLocale = english;

  static const List<Locale> supportedLocales = [english, arabic];

  static bool isSupported(String languageCode) {
    return supportedLocales.any(
      (locale) => locale.languageCode == languageCode,
    );
  }
}
