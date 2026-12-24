import 'package:flutter/material.dart';

import '../animations/app_motion.dart';

class AppCircularProgress extends StatelessWidget {
  const AppCircularProgress({
    super.key,
    required this.progress,
    this.size = 120,
    this.strokeWidth = 8,
    this.color,
    this.trackColor,
    this.child,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? trackColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final value = progress.isFinite ? progress.clamp(0.0, 1.0).toDouble() : 0.0;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: AnimatedProgress(
              value: value,
              builder: (animatedValue) {
                return CircularProgressIndicator(
                  value: animatedValue,
                  strokeWidth: strokeWidth,
                  strokeCap: StrokeCap.round,
                  color: color ?? colors.primary,
                  backgroundColor: trackColor ?? colors.surfaceContainerHighest,
                );
              },
            ),
          ),

          ?child,
        ],
      ),
    );
  }
}
