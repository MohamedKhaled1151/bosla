import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/localized_time_formatter.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';

import '../../logic/analytics_cubit.dart';

class AnalyticsShareButton extends StatelessWidget {
  const AnalyticsShareButton({super.key, required this.analytics});

  final AnalyticsState analytics;

  String _createReport(BuildContext context) {
    final l10n = context.l10n;

    final localizations = MaterialLocalizations.of(context);

    final start = analytics.periodStart;

    final end = DateTime(
      analytics.periodEnd.year,
      analytics.periodEnd.month,
      analytics.periodEnd.day - 1,
    );

    final period = analytics.period == 'weekly'
        ? l10n.lastSevenDays
        : l10n.today;

    return '''
${l10n.appName}
${l10n.appTagline}

${l10n.productivityReport} — $period

${localizations.formatShortDate(start)} - ${localizations.formatShortDate(end)}

${l10n.trackedTime}: ${LocalizedTimeFormatter.duration(context, analytics.trackedSeconds)}

${l10n.dailyAverage}: ${LocalizedTimeFormatter.duration(context, analytics.averageDailySeconds)}

${l10n.completedSessionsLabel}: ${LocalizedTimeFormatter.number(context, analytics.visibleSessions.length)}

${l10n.tasksCompleted}: ${LocalizedTimeFormatter.number(context, analytics.completedTasks)}

${l10n.goalsCompleted}: ${LocalizedTimeFormatter.number(context, analytics.completedGoals)}
''';
  }

  Future<void> _share(BuildContext context) async {
    try {
      final renderObject = context.findRenderObject();

      final origin = renderObject is RenderBox && renderObject.hasSize
          ? renderObject.localToGlobal(Offset.zero) & renderObject.size
          : null;

      await SharePlus.instance.share(
        ShareParams(
          title: context.l10n.productivityReport,

          subject: context.l10n.productivityReport,

          text: _createReport(context),

          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (!context.mounted) return;

      AppSnackBar.error(context, context.l10n.shareReportError);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.shareReport,

      onPressed: analytics.isLoading || analytics.error != null
          ? null
          : () => _share(context),

      icon: Icon(Icons.ios_share_rounded, color: context.colorScheme.primary),
    );
  }
}
