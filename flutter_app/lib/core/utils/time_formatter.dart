abstract final class TimeFormatter {
  static String formatDuration(Duration duration) {
    final safeDuration = duration.isNegative ? Duration.zero : duration;

    final hours = safeDuration.inHours.toString().padLeft(2, '0');

    final minutes = safeDuration.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');

    final seconds = safeDuration.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');

    return '$hours:$minutes:$seconds';
  }

  static String formatMinutesSeconds(Duration duration) {
    final safeDuration = duration.isNegative ? Duration.zero : duration;

    final minutes = safeDuration.inMinutes.toString().padLeft(2, '0');

    final seconds = safeDuration.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');

    return '$minutes:$seconds';
  }

  static String formatCompact(Duration duration) {
    final safeDuration = duration.isNegative ? Duration.zero : duration;

    final hours = safeDuration.inHours;
    final minutes = safeDuration.inMinutes.remainder(60);

    if (hours == 0) {
      return '${minutes}m';
    }

    if (minutes == 0) {
      return '${hours}h';
    }

    return '${hours}h ${minutes}m';
  }

  static String formatSeconds(int seconds) {
    return formatDuration(Duration(seconds: seconds));
  }

  static double progress({
    required Duration elapsed,
    required Duration target,
  }) {
    if (target.inMilliseconds <= 0) {
      return 0.0;
    }

    return (elapsed.inMilliseconds / target.inMilliseconds)
        .clamp(0.0, 1.0)
        .toDouble();
  }
}
