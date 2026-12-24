import '../../../core/data/models/activity/activity_model.dart';
import '../../../core/data/models/studio/studio_project_model.dart';

enum StudioFailure {
  load,
  save,
  conflict,
}

class StudioState {
  const StudioState({
    this.projects = const [],
    this.activities = const [],
    this.isLoading = true,
    this.isSaving = false,
    this.failure,
  });

  final List<StudioProjectModel> projects;
  final List<ActivityModel> activities;

  final bool isLoading;
  final bool isSaving;

  final StudioFailure? failure;

  List<StudioProjectModel> get activeProjects =>
      projects.where((item) => !item.isArchived).toList();

  List<StudioProjectModel> get archivedProjects =>
      projects.where((item) => item.isArchived).toList();

  int get totalTrackedSeconds => projects.fold(
    0,
        (total, project) => total + project.trackedSeconds,
  );

  List<ActivityModel> get availableActivities {
    final linkedIds = projects
        .map((project) => project.activityId)
        .toSet();

    return activities.where((activity) {
      return !activity.isArchived &&
          !linkedIds.contains(activity.id);
    }).toList();
  }

  StudioState copyWith({
    List<StudioProjectModel>? projects,
    List<ActivityModel>? activities,
    bool? isLoading,
    bool? isSaving,
    StudioFailure? failure,
    bool clearFailure = false,
  }) {
    return StudioState(
      projects: projects ?? this.projects,
      activities: activities ?? this.activities,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      failure: clearFailure
          ? null
          : failure ?? this.failure,
    );
  }
}