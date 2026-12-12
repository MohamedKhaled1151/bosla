class FocusLaunchArguments {
  const FocusLaunchArguments({
    required this.title,
    this.activityId,
    this.taskId,
    this.planItemId,
    this.durationSeconds,
  });

  final String title;
  final String? activityId;
  final String? taskId;
  final String? planItemId;
  final int? durationSeconds;

  bool get isLinked => taskId != null || planItemId != null;
}
