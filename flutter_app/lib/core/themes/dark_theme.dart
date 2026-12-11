import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_theme.dart';

abstract final class DarkTheme {
  static ThemeData get theme {
    const colors = ColorScheme.dark(
      primary: AppColors.primaryLight,
      onPrimary: AppColors.darkBackground,

      primaryContainer: AppColors.primaryDark,
      onPrimaryContainer: AppColors.white,

      secondary: AppColors.aiPrimary,
      onSecondary: AppColors.white,

      surface: AppColors.darkBackground,
      onSurface: AppColors.darkTextPrimary,

      surfaceContainer: AppColors.darkSurface,

      surfaceContainerHighest: AppColors.darkSurfaceElevated,

      onSurfaceVariant: AppColors.darkTextSecondary,

      outline: AppColors.darkBorder,

      error: AppColors.error,
      onError: AppColors.black,

      inverseSurface: AppColors.lightSurface,
      onInverseSurface: AppColors.lightTextPrimary,
    );

    return AppTheme.build(colorScheme: colors);
  }
}
