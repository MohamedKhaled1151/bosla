class PlanItemRequest {
  const PlanItemRequest({
    required this.planId,
    required this.title,
    required this.scheduledStart,
    required this.scheduledEnd,
    this.activityId,
    this.taskId,
    this.description,
    this.itemType = 'activity',
    this.priority = 'medium',
    this.isFixed = false,
  });

  final String planId;
  final String title;

  final String? activityId;
  final String? taskId;
  final String? description;

  final String itemType;
  final String priority;

  final DateTime scheduledStart;
  final DateTime scheduledEnd;

  final bool isFixed;

  Map<String, dynamic> toJson({bool includePlanId = true}) {
    return {
      if (includePlanId) 'plan_id': planId,
      'title': title.trim(),
      'activity_id': activityId,
      'task_id': taskId,
      'description': description,
      'item_type': itemType,
      'scheduled_start': scheduledStart.toUtc().toIso8601String(),
      'scheduled_end': scheduledEnd.toUtc().toIso8601String(),
      'priority': priority,
      'is_fixed': isFixed,
    };
  }
}
