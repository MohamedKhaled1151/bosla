class PlanModel {
  const PlanModel({
    required this.id,
    required this.title,
    required this.planType,
    required this.status,
    required this.startDate,
    required this.endDate,
    required this.timezone,
    this.description,
  });

  final String id;
  final String title;
  final String planType;
  final String status;
  final String timezone;

  final String? description;

  final DateTime startDate;
  final DateTime endDate;

  bool get isDaily => planType == 'daily';
  bool get isWeekly => planType == 'weekly';

  bool get isActive => status == 'active';
  bool get isDraft => status == 'draft';
  bool get isCompleted => status == 'completed';

  bool containsDate(DateTime date) {
    final selected = DateTime(date.year, date.month, date.day);

    return !selected.isBefore(startDate) && !selected.isAfter(endDate);
  }

  factory PlanModel.fromJson(Map<String, dynamic> json) {
    return PlanModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      planType: json['plan_type'] as String,
      status: json['status'] as String,
      timezone: json['timezone'] as String? ?? 'UTC',
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
    );
  }
}
