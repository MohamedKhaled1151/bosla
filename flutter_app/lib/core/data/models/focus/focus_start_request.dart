class FocusStartRequest {
  const FocusStartRequest({
    required this.activityId,
    this.projectId,
    this.taskId,
    this.planItemId,
    this.deviceId,
    this.sessionType = 'stopwatch',
    this.targetDurationSeconds,
    this.sourcePlatform = 'android',
    this.notes,
  });

  final String activityId;

  final String? projectId;

  final String? taskId;

  final String? planItemId;

  final String? deviceId;

  final String sessionType;

  final int? targetDurationSeconds;

  final String sourcePlatform;

  final String? notes;

  Map<String, dynamic> toJson() {
    return {
      'activity_id': activityId,

      'project_id': projectId,

      'task_id': taskId,

      'plan_item_id': planItemId,

      'device_id': deviceId,

      'session_type': sessionType,

      'target_duration_seconds': targetDurationSeconds,

      'source_platform': sourcePlatform,

      'notes': notes,
    };
  }
}