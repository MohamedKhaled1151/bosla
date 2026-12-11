import 'package:flutter/material.dart';
import '../../constants/app_sizes.dart';

abstract final class AppNavigationTheme {
  static NavigationBarThemeData build(ColorScheme colors) {
    return NavigationBarThemeData(
      height: AppSizes.bottomNavHeight,
      elevation: 0,
      backgroundColor: colors.surfaceContainer,
      surfaceTintColor: Colors.transparent,

      indicatorColor: colors.primary.withValues(alpha: 0.15),

      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
        final selected = states.contains(WidgetState.selected);

        return TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          color: selected ? colors.primary : colors.onSurfaceVariant,
        );
      }),

      iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
        final selected = states.contains(WidgetState.selected);

        return IconThemeData(
          size: 24,
          color: selected ? colors.primary : colors.onSurfaceVariant,
        );
      }),
    );
  }
}
