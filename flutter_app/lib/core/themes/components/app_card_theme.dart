import 'package:flutter/material.dart';
import '../app_radius.dart';

abstract final class AppCardTheme {
  static CardThemeData build(ColorScheme colors) {
    return CardThemeData(
      color: colors.surfaceContainer,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.cardRadius,
        side: BorderSide(color: colors.outline),
      ),
    );
  }
}
