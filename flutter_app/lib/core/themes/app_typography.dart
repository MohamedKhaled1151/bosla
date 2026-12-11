import 'package:flutter/material.dart';

abstract final class AppTypography {
  // Font Families
  static const String englishFont = 'Inter';
  static const String arabicFont = 'Cairo';

  // Font Sizes
  static const double displayLarge = 48;
  static const double displayMedium = 40;
  static const double displaySmall = 32;

  static const double headlineLarge = 28;
  static const double headlineMedium = 24;
  static const double headlineSmall = 22;

  static const double titleLarge = 20;
  static const double titleMedium = 18;
  static const double titleSmall = 16;

  static const double bodyLarge = 16;
  static const double bodyMedium = 14;
  static const double bodySmall = 12;

  static const double labelLarge = 14;
  static const double labelMedium = 12;
  static const double labelSmall = 10;

  static const double timerSize = 56;

  // Font Weights
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
  static const FontWeight extraBold = FontWeight.w800;
}
