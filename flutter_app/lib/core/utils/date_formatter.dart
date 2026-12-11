import 'package:intl/intl.dart';

abstract final class DateFormatter {
  static String formatDate(DateTime date, {String? locale}) {
    return DateFormat('dd MMM yyyy', locale).format(date.toLocal());
  }

  static String formatFullDate(DateTime date, {String? locale}) {
    return DateFormat('EEEE, dd MMMM yyyy', locale).format(date.toLocal());
  }

  static String formatDayName(DateTime date, {String? locale}) {
    return DateFormat('EEEE', locale).format(date.toLocal());
  }

  static String formatMonth(DateTime date, {String? locale}) {
    return DateFormat('MMMM yyyy', locale).format(date.toLocal());
  }

  static String formatApiDate(DateTime date) {
    return DateFormat('yyyy-MM-dd', 'en').format(date.toLocal());
  }

  static String formatApiDateTime(DateTime date) {
    return date.toUtc().toIso8601String();
  }

  static String formatTime(DateTime date, {String? locale}) {
    return DateFormat('hh:mm a', locale).format(date.toLocal());
  }

  static bool isToday(DateTime date) {
    return isSameDay(date.toLocal(), DateTime.now());
  }

  static bool isSameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }

  static DateTime startOfDay(DateTime date) {
    final local = date.toLocal();

    return DateTime(local.year, local.month, local.day);
  }

  static DateTime startOfWeek(DateTime date) {
    final local = startOfDay(date);

    return DateTime(
      local.year,
      local.month,
      local.day - (local.weekday - DateTime.monday),
    );
  }
}
