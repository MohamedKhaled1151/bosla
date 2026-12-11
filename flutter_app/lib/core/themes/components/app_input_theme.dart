import 'package:flutter/material.dart';
import '../app_radius.dart';
import '../app_spacing.dart';

abstract final class AppInputTheme {
  static InputDecorationTheme build(ColorScheme colors) {
    return InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerHighest,
      contentPadding: AppSpacing.inputPadding,

      hintStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 14),

      labelStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 14),

      prefixIconColor: colors.onSurfaceVariant,
      suffixIconColor: colors.onSurfaceVariant,

      border: _border(colors.outline),

      enabledBorder: _border(colors.outline),

      focusedBorder: _border(colors.primary, width: 1.5),

      errorBorder: _border(colors.error),

      focusedErrorBorder: _border(colors.error, width: 1.5),

      disabledBorder: _border(colors.outline.withValues(alpha: 0.4)),

      errorStyle: TextStyle(color: colors.error, fontSize: 12),
    );
  }

  static OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: AppRadius.inputRadius,
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
