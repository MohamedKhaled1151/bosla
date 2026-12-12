class GoalModel {
  const GoalModel({
    required this.id,
    required this.title,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.description,
    this.targetDate,
    this.completedAt,
  });

  final String id;
  final String title;
  final String priority;
  final String status;

  final String? description;

  final DateTime createdAt;
  final DateTime? targetDate;
  final DateTime? completedAt;

  bool get isActive => status == 'active';

  bool get isPaused => status == 'paused';

  bool get isCompleted => status == 'completed';

  bool get isCancelled => status == 'cancelled';

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    return GoalModel(
      id: json['id'] as String,
      title: json['title'] as String,
      priority: json['priority'] as String? ?? 'medium',
      status: json['status'] as String,
      description: json['description'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      targetDate: json['target_date'] == null
          ? null
          : DateTime.parse(json['target_date'] as String),
      completedAt: json['completed_at'] == null
          ? null
          : DateTime.parse(json['completed_at'] as String),
    );
  }
}
