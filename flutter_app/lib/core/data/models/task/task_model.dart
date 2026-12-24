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
    this.projectId,
    this.estimatedDurationSeconds,
    this.scheduledDate,
    this.scheduledTime,
    this.dueAt,
    this.completedAt,
    this.checklist = const [],
  });

  final String id;
  final String title;
  final String priority;
  final String status;

  final String? description;
  final String? goalId;
  final String? activityId;
  final String? projectId;

  final int? estimatedDurationSeconds;

  final DateTime createdAt;
  final DateTime? scheduledDate;
  final String? scheduledTime;
  final DateTime? dueAt;
  final DateTime? completedAt;

  final List<Map<String, dynamic>> checklist;

  // Task Status

  bool get isPending => status == 'pending';

  bool get isInProgress => status == 'in_progress';

  bool get isCompleted => status == 'completed';

  bool get isCancelled => status == 'cancelled';

  bool get isOverdue =>
      dueAt != null &&
          !isCompleted &&
          !isCancelled &&
          dueAt!.isBefore(DateTime.now());

  // Relationships

  bool get hasProject => projectId != null;

  bool get hasGoal => goalId != null;

  bool get hasActivity => activityId != null;

  bool get isScheduled => scheduledDate != null;

  // Checklist Progress

  int get checklistCount => checklist.length;

  int get completedChecklistCount {
    return checklist
        .where((item) => item['done'] == true)
        .length;
  }

  double get checklistProgress {
    if (checklist.isEmpty) {
      return isCompleted ? 1.0 : 0.0;
    }

    return completedChecklistCount / checklist.length;
  }

  int get checklistPercentage {
    return (checklistProgress * 100).round();
  }

  // Schedule

  bool scheduledFor(DateTime date) {
    final scheduled = scheduledDate;

    if (scheduled == null) return false;

    return scheduled.year == date.year &&
        scheduled.month == date.month &&
        scheduled.day == date.day;
  }

  bool get isToday => scheduledFor(DateTime.now());

  bool get isTomorrow {
    final now = DateTime.now();

    return scheduledFor(
      DateTime(now.year, now.month, now.day + 1),
    );
  }

  // JSON Mapping

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final rawTime = json['scheduled_time'] as String?;

    return TaskModel(
      id: json['id'] as String,

      title: json['title'] as String,

      priority: json['priority'] as String? ?? 'medium',

      status: json['status'] as String,

      description: json['description'] as String?,

      goalId: json['goal_id'] as String?,

      activityId: json['activity_id'] as String?,

      projectId: json['project_id'] as String?,

      estimatedDurationSeconds:
      (json['estimated_duration_seconds'] as num?)?.toInt(),

      createdAt: DateTime.parse(
        json['created_at'] as String,
      ),

      scheduledDate: DateTime.tryParse(
        json['scheduled_date'] as String? ?? '',
      ),

      scheduledTime: rawTime != null && rawTime.length >= 5
          ? rawTime.substring(0, 5)
          : null,

      dueAt: json['due_at'] == null
          ? null
          : DateTime.parse(json['due_at'] as String),

      completedAt: json['completed_at'] == null
          ? null
          : DateTime.parse(json['completed_at'] as String),

      checklist: (json['checklist'] as List? ?? const [])
          .map(
            (item) => Map<String, dynamic>.from(item as Map),
      )
          .toList(),
    );
  }
}