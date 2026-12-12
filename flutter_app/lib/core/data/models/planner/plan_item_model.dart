class PlanItemModel {
  const PlanItemModel({
    required this.id,
    required this.planId,
    required this.title,
    required this.itemType,
    required this.scheduledStart,
    required this.scheduledEnd,
    required this.priority,
    required this.status,
    required this.isFixed,
    this.activityId,
    this.taskId,
    this.description,
  });

  final String id;
  final String planId;
  final String title;
  final String itemType;
  final String priority;
  final String status;

  final String? activityId;
  final String? taskId;
  final String? description;

  final DateTime scheduledStart;
  final DateTime scheduledEnd;

  final bool isFixed;

  bool get isCompleted => status == 'completed';
  bool get isCancelled => status == 'cancelled';
  bool get isSkipped => status == 'skipped';

  bool get isBreak => itemType == 'break';

  int get durationMinutes => scheduledEnd.difference(scheduledStart).inMinutes;

  factory PlanItemModel.fromJson(Map<String, dynamic> json) {
    return PlanItemModel(
      id: json['id'] as String,
      planId: json['plan_id'] as String,
      title: json['title'] as String,
      itemType: json['item_type'] as String,
      priority: json['priority'] as String? ?? 'medium',
      status: json['status'] as String,
      isFixed: json['is_fixed'] as bool? ?? false,
      activityId: json['activity_id'] as String?,
      taskId: json['task_id'] as String?,
      description: json['description'] as String?,
      scheduledStart: DateTime.parse(
        json['scheduled_start'] as String,
      ).toLocal(),
      scheduledEnd: DateTime.parse(json['scheduled_end'] as String).toLocal(),
    );
  }
}
