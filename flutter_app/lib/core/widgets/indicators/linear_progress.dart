import 'package:flutter/material.dart';

class AppLinearProgress extends StatelessWidget {
  const AppLinearProgress({
    super.key,
    required this.progress,
    this.height = 8,
    this.color,
    this.backgroundColor,
  });

  final double progress;
  final double height;
  final Color? color;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final value = progress.isFinite ? progress.clamp(0.0, 1.0).toDouble() : 0.0;

    return LinearProgressIndicator(
      value: value,
      minHeight: height,
      color: color ?? colors.primary,
      backgroundColor: backgroundColor ?? colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(999),
    );
  }
}
