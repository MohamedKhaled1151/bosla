import 'package:flutter/material.dart';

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

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280, maxHeight: 280),
      child: AspectRatio(
        aspectRatio: 1,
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
              child: CircularProgressIndicator(
                value: isFocus ? progress : 1,
                strokeWidth: 10,
                strokeCap: StrokeCap.round,
                color: isPaused ? colors.tertiary : colors.primary,
              ),
            ),

            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatFocusTime(seconds),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  isPaused
                      ? 'PAUSED'
                      : isFocus
                      ? 'REMAINING'
                      : 'ELAPSED TIME',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
