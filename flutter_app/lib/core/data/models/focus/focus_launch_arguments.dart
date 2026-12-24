class FocusLaunchArguments {
  const FocusLaunchArguments({
    required this.title,
    this.activityId,
    this.projectId,
    this.taskId,
    this.planItemId,
    this.durationSeconds,
    this.quickTimer = false,
  });

  final String title;

  final String? activityId;

  final String? projectId;

  final String? taskId;

  final String? planItemId;

  final int? durationSeconds;

  final bool quickTimer;

  bool get isLinked =>
      taskId != null ||
          projectId != null ||
          planItemId != null;

  bool get isProjectSession => projectId != null;

  bool get isTaskSession => taskId != null;
}