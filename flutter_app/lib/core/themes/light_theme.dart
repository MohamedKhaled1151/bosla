import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_theme.dart';

abstract final class LightTheme {
  static ThemeData get theme {
    const colors = ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.white,

      primaryContainer: Color(0xFFDBEAFE),
      onPrimaryContainer: AppColors.primaryDark,

      secondary: AppColors.aiPrimary,
      onSecondary: AppColors.white,

      surface: AppColors.lightBackground,
      onSurface: AppColors.lightTextPrimary,

      surfaceContainer: AppColors.lightSurface,

      surfaceContainerHighest: AppColors.lightSurfaceElevated,

      onSurfaceVariant: AppColors.lightTextSecondary,

      outline: AppColors.lightBorder,

      error: Color(0xFFB91C1C),
      onError: AppColors.white,

      inverseSurface: AppColors.darkSurface,
      onInverseSurface: AppColors.darkTextPrimary,
    );

    return AppTheme.build(colorScheme: colors);
  }
}
