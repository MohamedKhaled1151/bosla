class TaskRequest {
  const TaskRequest({
    required this.title,
    this.description,
    this.goalId,
    this.activityId,
    this.priority = 'medium',
    this.estimatedDurationSeconds,
    this.dueAt,
  });

  final String title;
  final String? description;
  final String? goalId;
  final String? activityId;

  final String priority;
  final int? estimatedDurationSeconds;
  final DateTime? dueAt;

  Map<String, dynamic> toJson() {
    return {
      'title': title.trim(),
      'description': description,
      'goal_id': goalId,
      'activity_id': activityId,
      'priority': priority,
      'estimated_duration_seconds': estimatedDurationSeconds,
      'due_at': dueAt?.toUtc().toIso8601String(),
    };
  }
}
