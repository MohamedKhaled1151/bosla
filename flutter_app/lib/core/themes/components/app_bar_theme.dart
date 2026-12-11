import 'package:flutter/material.dart';

abstract final class AppBarThemeConfig {
  static AppBarTheme build(ColorScheme colors) {
    return AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,

      iconTheme: IconThemeData(color: colors.onSurface, size: 24),

      titleTextStyle: TextStyle(
        color: colors.onSurface,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
