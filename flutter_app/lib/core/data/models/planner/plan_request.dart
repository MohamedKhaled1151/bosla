class PlanRequest {
  const PlanRequest({
    required this.title,
    required this.startDate,
    required this.endDate,
    this.planType = 'daily',
    this.timezone = 'Africa/Cairo',
    this.description,
  });

  final String title;
  final String planType;
  final String timezone;
  final String? description;

  final DateTime startDate;
  final DateTime endDate;

  static String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title.trim(),
      'description': description,
      'plan_type': planType,
      'start_date': formatDate(startDate),
      'end_date': formatDate(endDate),
      'timezone': timezone,
    };
  }
}
