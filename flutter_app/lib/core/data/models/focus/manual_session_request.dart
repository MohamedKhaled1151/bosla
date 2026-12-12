class ManualSessionRequest {
  const ManualSessionRequest({
    required this.activityId,
    required this.startedAt,
    required this.endedAt,
    this.taskId,
    this.notes,
    this.sourcePlatform = 'android',
  });

  final String activityId;
  final String? taskId;

  final DateTime startedAt;
  final DateTime endedAt;

  final String? notes;
  final String sourcePlatform;

  Map<String, dynamic> toJson() {
    return {
      'activity_id': activityId,
      'task_id': taskId,
      'started_at': startedAt.toUtc().toIso8601String(),
      'ended_at': endedAt.toUtc().toIso8601String(),
      'notes': notes,
      'source_platform': sourcePlatform,
    };
  }
}
