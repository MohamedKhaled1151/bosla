import 'package:flutter/material.dart';

abstract final class AppColors {
  // Brand Colors
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color primaryDark = Color(0xFF1D4ED8);

  // Dark Theme
  static const Color darkBackground = Color(0xFF0D1426);
  static const Color darkSurface = Color(0xFF151F33);
  static const Color darkSurfaceElevated = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF2A3952);

  // Light Theme
  static const Color lightBackground = Color(0xFFF5F7FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);

  // Dark Typography
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFA5B4CC);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  // Light Typography
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
  static const Color lightTextMuted = Color(0xFF64748B);

  // Semantic Colors
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF38BDF8);

  // AI Colors
  static const Color aiPrimary = Color(0xFF8B5CF6);
  static const Color aiSecondary = Color(0xFF6366F1);
  static const Color aiLight = Color(0xFFA78BFA);

  // Activity Colors
  static const Color study = Color(0xFF3B82F6);
  static const Color work = Color(0xFF8B5CF6);
  static const Color health = Color(0xFF10B981);
  static const Color personal = Color(0xFFF59E0B);
  static const Color entertainment = Color(0xFFEC4899);
  static const Color rest = Color(0xFF64748B);

  // Neutral Colors
  static const Color white = Colors.white;
  static const Color black = Colors.black;
  static const Color transparent = Colors.transparent;

  static const Color disabled = Color(0xFF94A3B8);
  static const Color overlay = Color(0x99000000);
}
