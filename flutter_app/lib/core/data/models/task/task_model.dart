class TaskModel {
  const TaskModel({
    required this.id,
    required this.title,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.description,
    this.goalId,
    this.activityId,
    this.estimatedDurationSeconds,
    this.dueAt,
    this.completedAt,
  });

  final String id;
  final String title;
  final String priority;
  final String status;

  final String? description;
  final String? goalId;
  final String? activityId;

  final int? estimatedDurationSeconds;

  final DateTime createdAt;
  final DateTime? dueAt;
  final DateTime? completedAt;

  bool get isPending => status == 'pending';

  bool get isInProgress => status == 'in_progress';

  bool get isCompleted => status == 'completed';

  bool get isCancelled => status == 'cancelled';

  bool get isOverdue =>
      dueAt != null &&
      !isCompleted &&
      !isCancelled &&
      dueAt!.isBefore(DateTime.now());

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'] as String,
      title: json['title'] as String,
      priority: json['priority'] as String? ?? 'medium',
      status: json['status'] as String,
      description: json['description'] as String?,
      goalId: json['goal_id'] as String?,
      activityId: json['activity_id'] as String?,
      estimatedDurationSeconds: (json['estimated_duration_seconds'] as num?)
          ?.toInt(),
      createdAt: DateTime.parse(json['created_at'] as String),
      dueAt: json['due_at'] == null
          ? null
          : DateTime.parse(json['due_at'] as String),
      completedAt: json['completed_at'] == null
          ? null
          : DateTime.parse(json['completed_at'] as String),
    );
  }
}
