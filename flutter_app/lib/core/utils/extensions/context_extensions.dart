import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';

extension ContextExtensions on BuildContext {
  // Theme
  ThemeData get theme => Theme.of(this);

  TextTheme get textTheme => theme.textTheme;

  ColorScheme get colorScheme => theme.colorScheme;

  bool get isDarkMode => theme.brightness == Brightness.dark;

  // Media Query
  MediaQueryData get mediaQuery => MediaQuery.of(this);

  double get screenWidth => mediaQuery.size.width;

  double get screenHeight => mediaQuery.size.height;

  double get topPadding => mediaQuery.padding.top;

  double get bottomPadding => mediaQuery.padding.bottom;

  // Keyboard
  bool get isKeyboardVisible => mediaQuery.viewInsets.bottom > 0;

  void hideKeyboard() {
    FocusScope.of(this).unfocus();
  }

  // Feedback
  void showSnackBar(String message) {
    ScaffoldMessenger.of(this).showSnackBar(SnackBar(content: Text(message)));
  }

  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
