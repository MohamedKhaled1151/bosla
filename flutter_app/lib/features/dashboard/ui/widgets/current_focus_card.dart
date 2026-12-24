import 'package:flutter/material.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';

class CurrentFocusCard extends StatelessWidget {
  const CurrentFocusCard({
    super.key,
    required this.title,
    required this.startedAt,
    required this.elapsedSeconds,
    required this.remainingSeconds,
    required this.progress,
    required this.isPaused,
    required this.isFocus,
    required this.isBusy,
    required this.onPauseResume,
    required this.onComplete,
  });

  final String title;

  final DateTime startedAt;

  final int elapsedSeconds;
  final int remainingSeconds;

  final double progress;

  final bool isPaused;
  final bool isFocus;
  final bool isBusy;

  final VoidCallback onPauseResume;
  final VoidCallback onComplete;

  String _duration(int seconds, bool arabic) {
    final duration = Duration(seconds: seconds < 0 ? 0 : seconds);

    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours == 0 && minutes == 0) {
      return arabic ? '${duration.inSeconds} ث' : '${duration.inSeconds}s';
    }

    return arabic ? '$hours س $minutes د' : '${hours}h ${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final typography = context.textTheme;

    final arabic = Localizations.localeOf(context).languageCode == 'ar';

    final safeProgress = progress.isFinite
        ? progress.clamp(0.0, 1.0).toDouble()
        : 0.0;

    final accent = isPaused ? AppColors.warning : AppColors.success;

    final startTime = TimeOfDay.fromDateTime(
      startedAt.toLocal(),
    ).format(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                arabic ? 'التركيز الحالي' : 'CURRENT FOCUS',
                style: typography.labelLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                  letterSpacing: arabic ? 0 : 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            Text(
              isPaused
                  ? (arabic ? 'متوقف مؤقتًا' : 'Paused')
                  : isFocus
                  ? '${(safeProgress * 100).floor()}%'
                  : (arabic ? 'قيد التسجيل' : 'Tracking'),
              style: typography.labelLarge?.copyWith(
                color: accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),

        AppSpacing.vertical16,

        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: typography.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        AppSpacing.vertical8,

                        Text(
                          arabic
                              ? 'بدأت الساعة $startTime'
                              : 'Started at $startTime',
                          style: typography.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  AppSpacing.horizontal8,

                  IconButton.filledTonal(
                    tooltip: isPaused
                        ? context.l10n.resume
                        : context.l10n.pause,
                    onPressed: isBusy ? null : onPauseResume,
                    style: IconButton.styleFrom(
                      backgroundColor: accent.withValues(alpha: 0.12),
                      foregroundColor: accent,
                    ),
                    icon: Icon(
                      isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    ),
                  ),

                  AppSpacing.horizontal4,

                  IconButton.filledTonal(
                    tooltip: arabic ? 'إنهاء الجلسة' : 'End session',
                    onPressed: isBusy ? null : onComplete,
                    style: IconButton.styleFrom(
                      backgroundColor: colors.primary.withValues(alpha: 0.12),
                      foregroundColor: colors.primary,
                    ),
                    icon: const Icon(Icons.check_rounded),
                  ),
                ],
              ),

              AppSpacing.vertical16,

              if (isFocus) ...[
                AppLinearProgress(
                  progress: safeProgress,
                  height: 9,
                  color: accent,
                ),

                AppSpacing.vertical12,
              ],

              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 16,
                runSpacing: 8,
                children: [
                  Text(
                    arabic
                        ? 'المنقضي ${_duration(elapsedSeconds, true)}'
                        : '${_duration(elapsedSeconds, false)} SPENT',
                    style: typography.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),

                  if (isFocus)
                    Text(
                      arabic
                          ? 'المتبقي ${_duration(remainingSeconds, true)}'
                          : '${_duration(remainingSeconds, false)} LEFT',
                      style: typography.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
