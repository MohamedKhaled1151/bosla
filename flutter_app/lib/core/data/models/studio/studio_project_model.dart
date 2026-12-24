class StudioProjectModel {
  const StudioProjectModel({
    required this.id,
    required this.activityId,
    required this.activityName,
    required this.name,
    required this.clientName,
    required this.billingType,
    required this.currency,
    required this.rateMinor,
    required this.paidMinor,
    required this.trackedSeconds,
    required this.totalMinor,
    required this.remainingMinor,
    required this.effectiveHourlyMinor,
    required this.isArchived,
    this.taskSeconds = const {},
  });

  final String id;

  final String activityId;

  final String activityName;

  final String name;

  final String clientName;

  final String billingType;

  final String currency;

  final int rateMinor;

  final int paidMinor;

  final int trackedSeconds;

  final int totalMinor;

  final int remainingMinor;

  final int effectiveHourlyMinor;

  final bool isArchived;

  final Map<String, int> taskSeconds;

  // Billing

  bool get isHourly => billingType == 'hourly';

  bool get isFixed => billingType == 'fixed';

  double get trackedHours => trackedSeconds / 3600;

  double get rate => rateMinor / 100;

  double get paid => paidMinor / 100;

  double get total => totalMinor / 100;

  double get remaining => remainingMinor / 100;

  double get effectiveHourlyRate =>
      effectiveHourlyMinor / 100;

  bool get isFullyPaid =>
      totalMinor > 0 && paidMinor >= totalMinor;

  double get paymentProgress {
    if (totalMinor <= 0) return 0;

    return (paidMinor / totalMinor)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  // Task Time Tracking

  int secondsForTask(String taskId) {
    return taskSeconds[taskId] ?? 0;
  }

  double hoursForTask(String taskId) {
    return secondsForTask(taskId) / 3600;
  }

  int? earningsForTaskMinor(String taskId) {
    if (!isHourly) return null;

    final seconds = secondsForTask(taskId);

    return (seconds * rateMinor + 1800) ~/ 3600;
  }

  // JSON Mapping

  factory StudioProjectModel.fromJson(
      Map<String, dynamic> json,
      ) {
    final rawTasks = Map<String, dynamic>.from(
      json['task_seconds'] as Map? ?? const {},
    );

    return StudioProjectModel(
      id: json['id'] as String,

      activityId: json['activity_id'] as String,

      activityName: json['activity_name'] as String,

      name: json['name'] as String,

      clientName: json['client_name'] as String,

      billingType: json['billing_type'] as String,

      currency: json['currency'] as String,

      rateMinor: (json['rate_minor'] as num).toInt(),

      paidMinor: (json['paid_minor'] as num).toInt(),

      trackedSeconds:
      (json['tracked_seconds'] as num).toInt(),

      totalMinor: (json['total_minor'] as num).toInt(),

      remainingMinor:
      (json['remaining_minor'] as num).toInt(),

      effectiveHourlyMinor:
      (json['effective_hourly_minor'] as num).toInt(),

      isArchived: json['is_archived'] as bool,

      taskSeconds: rawTasks.map(
            (key, value) => MapEntry(
          key,
          (value as num).toInt(),
        ),
      ),
    );
  }
}