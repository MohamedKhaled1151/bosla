import 'package:flutter/material.dart';
import '../app_colors.dart';
import '../app_radius.dart';
import '../../constants/app_sizes.dart';

abstract final class AppButtonTheme {
  static ElevatedButtonThemeData elevated(ColorScheme colors) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        disabledBackgroundColor: AppColors.disabled,
        minimumSize: const Size(0, AppSizes.buttonHeight),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }

  static OutlinedButtonThemeData outlined(ColorScheme colors) {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.primary,
        minimumSize: const Size(0, AppSizes.buttonHeight),
        side: BorderSide(color: colors.outline),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.buttonRadius),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );
  }

  static TextButtonThemeData text(ColorScheme colors) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.primary,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }
}
