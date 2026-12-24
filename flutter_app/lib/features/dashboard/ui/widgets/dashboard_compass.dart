import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/widgets/animations/app_motion.dart';

class DashboardCompass extends StatelessWidget {
  const DashboardCompass({
    super.key,
    required this.seconds,
    required this.progress,
    required this.isPaused,
    required this.isFocus,
    required this.isActive,
    required this.onTap,
  });

  final int seconds;
  final double progress;

  final bool isPaused;
  final bool isFocus;
  final bool isActive;

  final VoidCallback onTap;

  String _formatTime(int value) {
    final duration = Duration(seconds: value < 0 ? 0 : value);

    final hours = duration.inHours;

    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');

    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:$minutes:$seconds';
    }

    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    final typography = context.textTheme;

    final arabic = Localizations.localeOf(context).languageCode == 'ar';

    final accent = isPaused ? AppColors.warning : AppColors.success;

    final safeProgress = progress.isFinite
        ? progress.clamp(0.0, 1.0).toDouble()
        : 0.0;

    final label = !isActive
        ? (arabic ? 'ابدأ جلسة' : 'START SESSION')
        : isPaused
        ? (arabic ? 'متوقف مؤقتًا' : 'PAUSED')
        : isFocus
        ? (arabic ? 'الوقت المتبقي' : 'REMAINING')
        : (arabic ? 'الوقت المنقضي' : 'ELAPSED');

    return Center(
      child: Semantics(
        button: true,
        label: label,
        value: _formatTime(seconds),
        child: GestureDetector(
          onTap: () {
            AppMotion.tap();
            onTap();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 256, maxHeight: 256),
            child: AspectRatio(
              aspectRatio: 1,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: safeProgress),
                duration: AppMotion.duration(
                  context,
                  const Duration(milliseconds: 650),
                ),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return CustomPaint(
                    painter: _CompassPainter(
                      progress: value,
                      accent: accent,
                      trackColor: colors.surfaceContainerHighest,
                      markerColor: colors.onSurfaceVariant,
                      isActive: isActive,
                    ),
                    child: child,
                  );
                },
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 38),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isActive) ...[
                          Icon(
                            Icons.play_arrow_rounded,
                            size: 48,
                            color: colors.primary,
                          ),

                          AppSpacing.vertical8,
                        ],

                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _formatTime(seconds),
                            textDirection: TextDirection.ltr,
                            style: typography.displayLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 60,
                              height: 1.1,
                              letterSpacing: -2,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),

                        AppSpacing.vertical8,

                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isPaused
                                  ? Icons.pause_circle_outline
                                  : Icons.schedule_rounded,
                              size: 14,
                              color: colors.onSurfaceVariant,
                            ),

                            AppSpacing.horizontal4,

                            Flexible(
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: typography.labelMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  letterSpacing: arabic ? 0 : 1,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  const _CompassPainter({
    required this.progress,
    required this.accent,
    required this.trackColor,
    required this.markerColor,
    required this.isActive,
  });

  final double progress;

  final Color accent;
  final Color trackColor;
  final Color markerColor;

  final bool isActive;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final radius = math.min(size.width, size.height) / 2;

    // Outer compass ring

    final outerPaint = Paint()
      ..color = accent.withValues(alpha: isActive ? 0.25 : 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;

    canvas.drawCircle(center, radius - 3, outerPaint);

    // Progress background

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;

    canvas.drawCircle(center, radius - 11, trackPaint);

    // Progress arc

    if (progress > 0) {
      final progressPaint = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - 11),
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        progressPaint,
      );
    }

    // Compass direction markers

    final markerPaint = Paint()
      ..color = markerColor.withValues(alpha: 0.65)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    for (int index = 0; index < 4; index++) {
      final angle = index * math.pi / 2;

      final start = Offset(
        center.dx + math.cos(angle) * (radius - 32),
        center.dy + math.sin(angle) * (radius - 32),
      );

      final end = Offset(
        center.dx + math.cos(angle) * (radius - 40),
        center.dy + math.sin(angle) * (radius - 40),
      );

      canvas.drawLine(start, end, markerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.accent != accent ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.markerColor != markerColor ||
        oldDelegate.isActive != isActive;
  }
}
