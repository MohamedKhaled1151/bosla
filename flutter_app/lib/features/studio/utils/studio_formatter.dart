
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

abstract final class StudioFormatter {
  static String money(
      BuildContext context,
      int minor,
      String currency,
      ) {
    final locale =
    Localizations.localeOf(context).toString();

    return NumberFormat.currency(
      locale: locale,
      name: currency,
      symbol: currency,
      decimalDigits: 2,
    ).format(minor / 100);
  }

  static String duration(
      BuildContext context,
      int seconds,
      ) {
    final locale =
    Localizations.localeOf(context).toString();

    final format = NumberFormat('00', locale);

    final value = Duration(
      seconds: seconds < 0 ? 0 : seconds,
    );

    final hours = format.format(value.inHours);

    final minutes = format.format(
      value.inMinutes.remainder(60),
    );

    final remainder = format.format(
      value.inSeconds.remainder(60),
    );

    return '$hours:$minutes:$remainder';
  }

  static String editableAmount(int minor) {
    final whole = minor ~/ 100;
    final fraction =
    (minor % 100).toString().padLeft(2, '0');

    return '$whole.$fraction';
  }

  static int? parseMinor(String input) {
    var value = input.trim();

    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';

    for (var i = 0; i < 10; i++) {
      value = value
          .replaceAll(arabic[i], '$i')
          .replaceAll(persian[i], '$i');
    }

    value = value
        .replaceAll('٫', '.')
        .replaceAll(',', '.');

    if (!RegExp(r'^\d+(\.\d{1,2})?$')
        .hasMatch(value)) {
      return null;
    }

    final parts = value.split('.');

    final whole = int.tryParse(parts.first);

    if (whole == null || whole > 1000000000) {
      return null;
    }

    final fraction = parts.length == 2
        ? int.parse(parts.last.padRight(2, '0'))
        : 0;

    final minor = whole * 100 + fraction;

    if (minor > 100000000000) return null;

    return minor;
  }
}