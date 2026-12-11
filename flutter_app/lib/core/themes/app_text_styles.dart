import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppTextStyles {
  static TextTheme textTheme({required bool isDark}) {
    final primary = isDark
        ? AppColors.darkTextPrimary
        : AppColors.lightTextPrimary;

    final secondary = isDark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return TextTheme(
      displayLarge: _style(48, FontWeight.w700, primary),
      displayMedium: _style(40, FontWeight.w700, primary),
      displaySmall: _style(32, FontWeight.w700, primary),

      headlineLarge: _style(28, FontWeight.w700, primary),
      headlineMedium: _style(24, FontWeight.w600, primary),
      headlineSmall: _style(22, FontWeight.w600, primary),

      titleLarge: _style(20, FontWeight.w600, primary),
      titleMedium: _style(18, FontWeight.w600, primary),
      titleSmall: _style(16, FontWeight.w500, primary),

      bodyLarge: _style(16, FontWeight.w400, primary),
      bodyMedium: _style(14, FontWeight.w400, secondary),
      bodySmall: _style(12, FontWeight.w400, secondary),

      labelLarge: _style(14, FontWeight.w600, primary),
      labelMedium: _style(12, FontWeight.w500, secondary),
      labelSmall: _style(10, FontWeight.w500, secondary),
    );
  }

  static TextStyle timer(BuildContext context) {
    return TextStyle(
      fontSize: AppTypography.timerSize,
      fontWeight: AppTypography.bold,
      color: Theme.of(context).colorScheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle _style(double size, FontWeight weight, Color color) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.4,
    );
  }
}
