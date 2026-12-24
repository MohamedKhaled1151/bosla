import 'package:flutter/material.dart';

import '../../../../core/data/models/studio/studio_project_model.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../utils/studio_formatter.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';


class StudioProjectCard extends StatelessWidget {
  const StudioProjectCard({
    super.key,
    required this.project,
    required this.onTap,
  });

  final StudioProjectModel project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final l10n = context.l10n;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Material(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    Icons.work_outline_rounded,
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),
              AppSpacing.horizontal12,
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name,
                      style: context.textTheme.titleMedium,
                    ),
                    AppSpacing.vertical4,
                    Text(
                      project.clientName,
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),

          AppSpacing.vertical16,

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                label: Text(
                  project.isHourly
                      ? l10n.studioHourly
                      : l10n.studioFixed,
                ),
              ),
              if (project.isArchived)
                Chip(
                  label: Text(l10n.studioArchived),
                ),
            ],
          ),

          AppSpacing.vertical12,

          Text(
            l10n.studioTrackedTime,
            style: context.textTheme.bodySmall,
          ),

          Text(
            StudioFormatter.duration(
              context,
              project.trackedSeconds,
            ),
            style: context.textTheme.headlineSmall,
            textDirection: TextDirection.ltr,
          ),

          AppSpacing.vertical12,

          Text(
            l10n.studioProjectValue,
            style: context.textTheme.bodySmall,
          ),

          Text(
            StudioFormatter.money(
              context,
              project.totalMinor,
              project.currency,
            ),
            style: context.textTheme.headlineSmall
                ?.copyWith(color: colors.primary),
          ),

          AppSpacing.vertical16,

          TweenAnimationBuilder<double>(
            tween: Tween(
              begin: 0,
              end: project.paymentProgress,
            ),
            duration: context.mediaQuery.disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 450),
            builder: (context, value, child) {
              return AppLinearProgress(
                progress: value,
              );
            },
          ),

          AppSpacing.vertical8,

          Text(
            '${l10n.studioReceived}: '
                '${StudioFormatter.money(
              context,
              project.paidMinor,
              project.currency,
            )}',
            style: context.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}