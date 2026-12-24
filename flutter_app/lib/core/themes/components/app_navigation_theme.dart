import 'package:flutter/material.dart';

abstract final class AppNavigationTheme {
  static NavigationBarThemeData build(ColorScheme c) {
    Color tint(Set<WidgetState> s) =>
        s.contains(WidgetState.selected) ? c.primary : c.onSurfaceVariant;
    return NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(size: 24, color: tint(s)),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 11,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
          color: tint(s),
        ),
      ),
    );
  }
}
