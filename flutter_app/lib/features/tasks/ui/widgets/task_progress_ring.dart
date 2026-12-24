
import 'package:flutter/material.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/animations/app_motion.dart';

class TaskProgressRing extends StatelessWidget {
  const TaskProgressRing({
    super.key,
    required this.completed,
    required this.total,
    this.size = 160,
  });

  final int completed;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final progress = total == 0
        ? 0.0
        : (completed / total).clamp(0.0, 1.0).toDouble();

    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(
          begin: 0,
          end: progress,
        ),

        duration: AppMotion.duration(
          context,
          const Duration(milliseconds: 700),
        ),

        curve: Curves.easeOutCubic,

        builder: (context, value, child) {
          return SizedBox.square(
            dimension: size,

            child: Stack(
              alignment: Alignment.center,

              children: [
                Positioned.fill(
                  child: CircularProgressIndicator(
                    value: value,

                    strokeWidth: 11,

                    strokeCap: StrokeCap.round,

                    color: AppColors.success,

                    backgroundColor:
                    colors.surfaceContainerHighest,
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(18),

                  child: FittedBox(
                    fit: BoxFit.scaleDown,

                    child: Column(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        Text(
                          '${(value * 100).round()}%',

                          style: context.textTheme.headlineLarge
                              ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),

                        AppSpacing.vertical4,

                        Text(
                          isArabic ? 'الإنجاز' : 'Progress',

                          style: context.textTheme.bodySmall
                              ?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}