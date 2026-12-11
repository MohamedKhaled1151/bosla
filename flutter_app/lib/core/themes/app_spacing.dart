import 'package:flutter/material.dart';
import '../constants/app_sizes.dart';

abstract final class AppSpacing {
  // Vertical Spacing
  static const Widget vertical4 = SizedBox(height: AppSizes.space4);

  static const Widget vertical8 = SizedBox(height: AppSizes.space8);

  static const Widget vertical12 = SizedBox(height: AppSizes.space12);

  static const Widget vertical16 = SizedBox(height: AppSizes.space16);

  static const Widget vertical24 = SizedBox(height: AppSizes.space24);

  static const Widget vertical32 = SizedBox(height: AppSizes.space32);

  static const Widget vertical48 = SizedBox(height: AppSizes.space48);

  // Horizontal Spacing
  static const Widget horizontal4 = SizedBox(width: AppSizes.space4);

  static const Widget horizontal8 = SizedBox(width: AppSizes.space8);

  static const Widget horizontal12 = SizedBox(width: AppSizes.space12);

  static const Widget horizontal16 = SizedBox(width: AppSizes.space16);

  static const Widget horizontal24 = SizedBox(width: AppSizes.space24);

  // Padding
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: AppSizes.horizontalPadding,
    vertical: AppSizes.verticalPadding,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(AppSizes.space16);

  static const EdgeInsets sectionPadding = EdgeInsets.all(AppSizes.space24);

  static const EdgeInsets inputPadding = EdgeInsets.symmetric(
    horizontal: AppSizes.space16,
    vertical: AppSizes.space16,
  );
}
