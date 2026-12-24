
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/data/models/studio/studio_project_model.dart';
import '../../../core/utils/extensions/context_extensions.dart';

import 'studio_formatter.dart';

abstract final class StudioReport {
  static Future<void> share(
      BuildContext context,
      StudioProjectModel project,
      ) async {
    final l10n = context.l10n;

    String money(int amount) {
      return StudioFormatter.money(
        context,
        amount,
        project.currency,
      );
    }

    final report = [
      '${l10n.studioTitle} — ${l10n.studioReportTitle}',
      '',
      '${l10n.studioProjectName}: ${project.name}',
      '${l10n.studioClientName}: ${project.clientName}',
      '',
      '${l10n.studioTrackedTime}: '
          '${StudioFormatter.duration(
        context,
        project.trackedSeconds,
      )}',
      '${project.isHourly ? l10n.studioHourlyRate : l10n.studioFixedPrice}: '
          '${money(project.rateMinor)}',
      '${l10n.studioProjectValue}: '
          '${money(project.totalMinor)}',
      '${l10n.studioReceived}: '
          '${money(project.paidMinor)}',
      '${l10n.studioRemaining}: '
          '${money(project.remainingMinor)}',
      '',
      l10n.studioReportFooter,
    ].join('\n');

    final object = context.findRenderObject();

    final origin = object is RenderBox &&
        object.hasSize
        ? object.localToGlobal(Offset.zero) & object.size
        : null;

    try {
      await SharePlus.instance.share(
        ShareParams(
          text: report,
          subject: project.name,
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (!context.mounted) return;

      context.showSnackBar(
        context.l10n.studioShareError,
      );
    }
  }
}