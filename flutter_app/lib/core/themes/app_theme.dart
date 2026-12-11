import 'package:flutter/material.dart';

import 'app_text_styles.dart';
import 'app_radius.dart';

import 'components/app_button_theme.dart';
import 'components/app_input_theme.dart';
import 'components/app_card_theme.dart';
import 'components/app_bar_theme.dart';
import 'components/app_navigation_theme.dart';

abstract final class AppTheme {
  static ThemeData build({required ColorScheme colorScheme}) {
    final isDark = colorScheme.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,

      primaryColor: colorScheme.primary,

      scaffoldBackgroundColor: colorScheme.surface,

      textTheme: AppTextStyles.textTheme(isDark: isDark),

      // Components
      elevatedButtonTheme: AppButtonTheme.elevated(colorScheme),

      outlinedButtonTheme: AppButtonTheme.outlined(colorScheme),

      textButtonTheme: AppButtonTheme.text(colorScheme),

      inputDecorationTheme: AppInputTheme.build(colorScheme),

      cardTheme: AppCardTheme.build(colorScheme),

      appBarTheme: AppBarThemeConfig.build(colorScheme),

      navigationBarTheme: AppNavigationTheme.build(colorScheme),

      // Divider
      dividerTheme: DividerThemeData(
        color: colorScheme.outline,
        thickness: 1,
        space: 1,
      ),

      // Icons
      iconTheme: IconThemeData(color: colorScheme.onSurface, size: 24),

      // Progress Indicator
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.surfaceContainerHighest,
        circularTrackColor: colorScheme.surfaceContainerHighest,
      ),

      // Bottom Sheet
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        modalBackgroundColor: colorScheme.surfaceContainer,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.bottomSheetRadius,
        ),
      ),

      // Dialog
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
      ),

      // Snackbar
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: TextStyle(
          color: colorScheme.onInverseSurface,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
      ),

      // Text Selection
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colorScheme.primary,
        selectionColor: colorScheme.primary.withValues(alpha: 0.25),
        selectionHandleColor: colorScheme.primary,
      ),
    );
  }
}
