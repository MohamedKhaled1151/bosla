import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../animations/app_motion.dart';
import '../../themes/app_radius.dart';

class SkeletonLoader extends StatelessWidget {
  const SkeletonLoader({
    super.key,
    this.width = double.infinity,
    this.height = 20,
    this.radius = AppRadius.md,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    if (!AppMotion.enabled(context)) {
      return placeholder;
    }

    return Shimmer.fromColors(
      period: const Duration(milliseconds: 1500),
      baseColor: colors.surfaceContainer,
      highlightColor: colors.surfaceContainerHighest,
      child: placeholder,
    );
  }
}
