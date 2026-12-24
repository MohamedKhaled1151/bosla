import 'package:flutter/material.dart';

import 'extensions/context_extensions.dart';

abstract final class LocalizedTimeFormatter {
  static String duration(BuildContext context, int seconds) {
    final l10n = context.l10n;

    final localizations = MaterialLocalizations.of(context);

    final total = seconds.abs();

    final hours = total ~/ 3600;

    final minutes = (total % 3600) ~/ 60;

    final remainingSeconds = total % 60;

    final parts = <String>[];

    if (hours > 0) {
      parts.add(l10n.durationHours(localizations.formatDecimal(hours)));
    }

    if (minutes > 0) {
      parts.add(l10n.durationMinutes(localizations.formatDecimal(minutes)));
    }

    if (remainingSeconds > 0 || parts.isEmpty) {
      parts.add(
        l10n.durationSeconds(localizations.formatDecimal(remainingSeconds)),
      );
    }

    return parts.join(' ');
  }

  static String number(BuildContext context, int value) {
    return MaterialLocalizations.of(context).formatDecimal(value);
  }

  static String percentage(BuildContext context, double ratio) {
    final value = ratio.isFinite ? (ratio * 100).round() : 0;

    return context.l10n.metricPercent(number(context, value));
  }
}
