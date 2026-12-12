class GoalRequest {
  const GoalRequest({
    required this.title,
    this.description,
    this.priority = 'medium',
    this.targetDate,
  });

  final String title;
  final String? description;
  final String priority;
  final DateTime? targetDate;

  String? _formatDate(DateTime? date) {
    if (date == null) return null;

    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title.trim(),
      'description': description,
      'priority': priority,
      'target_date': _formatDate(targetDate),
    };
  }
}
