import 'package:flutter/material.dart';

import '../../../../core/widgets/animations/app_motion.dart';
import '../../../../core/themes/app_colors.dart';

String formatFocusTime(int seconds) {
  final duration = Duration(seconds: seconds < 0 ? 0 : seconds);

  final hours = duration.inHours.toString().padLeft(2, '0');

  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');

  final secs = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

  return '$hours:$minutes:$secs';
}

class FocusTimer extends StatelessWidget {
  const FocusTimer({
    super.key,
    required this.seconds,
    required this.isFocus,
    required this.isPaused,
    required this.progress,
  });

  final int seconds;
  final bool isFocus;
  final bool isPaused;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final accent = isPaused ? AppColors.warning : colors.primary;

    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final String label;

    if (isPaused) {
      label = isArabic ? 'متوقف مؤقتًا' : 'PAUSED';
    } else if (isFocus) {
      label = isArabic ? 'الوقت المتبقي' : 'REMAINING';
    } else {
      label = isArabic ? 'الوقت المنقضي' : 'ELAPSED TIME';
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280, maxHeight: 280),

      child: AspectRatio(
        aspectRatio: 1,

        child: AnimatedContainer(
          duration: AppMotion.duration(context),

          padding: const EdgeInsets.all(10),

          decoration: BoxDecoration(
            shape: BoxShape.circle,

            gradient: RadialGradient(
              colors: [accent.withValues(alpha: 0.08), Colors.transparent],
            ),

            border: Border.all(color: accent.withValues(alpha: 0.15)),

            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: isPaused ? 0.03 : 0.10),
                blurRadius: 28,
              ),
            ],
          ),

          child: Stack(
            alignment: Alignment.center,

            children: [
              Positioned.fill(
                child: CircularProgressIndicator(
                  value: 1,
                  strokeWidth: 10,
                  color: colors.surfaceContainerHighest,
                ),
              ),

              Positioned.fill(
                child: AnimatedProgress(
                  value: isFocus ? progress : 1.0,

                  builder: (value) {
                    return CircularProgressIndicator(
                      value: value,
                      strokeWidth: 10,
                      strokeCap: StrokeCap.round,
                      color: accent,
                    );
                  },
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(25),

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    AnimatedSwitcher(
                      duration: AppMotion.duration(context),

                      child: Icon(
                        isPaused
                            ? Icons.pause_circle_outline
                            : Icons.center_focus_strong_rounded,

                        key: ValueKey(isPaused),

                        size: 24,
                        color: accent,
                      ),
                    ),

                    const SizedBox(height: 12),

                    FittedBox(
                      fit: BoxFit.scaleDown,

                      child: Text(
                        formatFocusTime(seconds),
                        textDirection: TextDirection.ltr,

                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w700,

                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    AnimatedSwitcher(
                      duration: AppMotion.duration(context),

                      child: Text(
                        label,
                        key: ValueKey(label),
                        textAlign: TextAlign.center,

                        style: theme.textTheme.labelMedium?.copyWith(
                          color: accent,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
