import 'package:flutter/material.dart';
import 'app_colors.dart';

abstract final class AppShadows {
  static const List<BoxShadow> small = [
    BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> medium = [
    BoxShadow(color: Color(0x26000000), blurRadius: 16, offset: Offset(0, 4)),
  ];

  static const List<BoxShadow> large = [
    BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static final List<BoxShadow> primaryGlow = [
    BoxShadow(
      color: AppColors.primary.withValues(alpha: 0.25),
      blurRadius: 24,
      spreadRadius: 2,
    ),
  ];

  static final List<BoxShadow> aiGlow = [
    BoxShadow(
      color: AppColors.aiPrimary.withValues(alpha: 0.25),
      blurRadius: 24,
      spreadRadius: 2,
    ),
  ];

  static final List<BoxShadow> successGlow = [
    BoxShadow(color: AppColors.success.withValues(alpha: 0.20), blurRadius: 16),
  ];
}
