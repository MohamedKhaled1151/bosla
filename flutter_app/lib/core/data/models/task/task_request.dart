class TaskRequest {
  const TaskRequest({
    required this.title,
    this.description,
    this.goalId,
    this.activityId,
    this.projectId,
    this.priority = 'medium',
    this.estimatedDurationSeconds,
    this.scheduledDate,
    this.scheduledTime,
    this.dueAt,
    this.checklist = const [],
  });

  final String title;

  final String? description;

  final String? goalId;

  final String? activityId;

  final String? projectId;

  final String priority;

  final int? estimatedDurationSeconds;

  final DateTime? scheduledDate;

  final String? scheduledTime;

  final DateTime? dueAt;

  final List<Map<String, dynamic>> checklist;

  Map<String, dynamic> toJson() {
    return {
      'title': title.trim(),

      'description': description,

      'goal_id': goalId,

      'activity_id': activityId,

      'project_id': projectId,

      'priority': priority,

      'estimated_duration_seconds': estimatedDurationSeconds,

      'scheduled_date': scheduledDate
          ?.toIso8601String()
          .split('T')
          .first,

      'scheduled_time': scheduledDate == null
          ? null
          : scheduledTime,

      'due_at': dueAt?.toUtc().toIso8601String(),

      'checklist': checklist
          .map(
            (item) => {
          'title': item['title'],
          'done': item['done'] == true,
        },
      )
          .toList(),
    };
  }
}