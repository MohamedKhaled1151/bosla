class FocusSessionModel {
  const FocusSessionModel({
    required this.id,
    required this.activityId,
    required this.sessionType,
    required this.status,
    required this.startedAt,
    this.endedAt,
    this.targetDurationSeconds,
    this.taskId,
    this.notes,
  });

  final String id;
  final String activityId;
  final String sessionType;
  final String status;

  final DateTime startedAt;
  final DateTime? endedAt;

  final int? targetDurationSeconds;
  final String? taskId;
  final String? notes;

  bool get isRunning => status == 'running';
  bool get isPaused => status == 'paused';

  bool get isActive => isRunning || isPaused;
  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';

  bool get isFocus => sessionType == 'focus';

  factory FocusSessionModel.fromJson(Map<String, dynamic> json) {
    return FocusSessionModel(
      id: json['id'] as String,
      activityId: json['activity_id'] as String,
      sessionType: json['session_type'] as String,
      status: json['status'] as String,
      startedAt: DateTime.parse(json['started_at'] as String).toUtc(),
      endedAt: json['ended_at'] == null
          ? null
          : DateTime.parse(json['ended_at'] as String).toUtc(),
      targetDurationSeconds: (json['target_duration_seconds'] as num?)?.toInt(),
      taskId: json['task_id'] as String?,
      notes: json['notes'] as String?,
    );
  }
}

class SessionPauseModel {
  const SessionPauseModel({required this.pausedAt, this.resumedAt});

  final DateTime pausedAt;
  final DateTime? resumedAt;

  factory SessionPauseModel.fromJson(Map<String, dynamic> json) {
    return SessionPauseModel(
      pausedAt: DateTime.parse(json['paused_at'] as String).toUtc(),
      resumedAt: json['resumed_at'] == null
          ? null
          : DateTime.parse(json['resumed_at'] as String).toUtc(),
    );
  }

  int durationSeconds(DateTime now) {
    final seconds = (resumedAt ?? now).difference(pausedAt).inSeconds;

    return seconds < 0 ? 0 : seconds;
  }
}
