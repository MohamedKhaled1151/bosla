import 'package:equatable/equatable.dart';

import '../../../core/data/models/task/task_model.dart';
import '../../../core/data/models/goal/goal_model.dart';
import '../../../core/data/models/activity/activity_model.dart';

class TasksState extends Equatable {
  const TasksState({
    this.tasks = const [],
    this.goals = const [],
    this.activities = const [],
    this.isLoading = true,
    this.isSaving = false,
    this.isReady = false,
    this.filter = 'all',
    this.searchQuery = '',
    this.errorMessage,
  });

  final List<TaskModel> tasks;
  final List<GoalModel> goals;
  final List<ActivityModel> activities;

  final bool isLoading;
  final bool isSaving;
  final bool isReady;

  final String filter;
  final String searchQuery;
  final String? errorMessage;

  int get completedCount => tasks.where((item) => item.isCompleted).length;

  int get pendingCount =>
      tasks.where((item) => item.isPending || item.isInProgress).length;

  int get overdueCount => tasks.where((item) => item.isOverdue).length;

  double get progress {
    final relevant = tasks.where((item) => !item.isCancelled).length;

    if (relevant == 0) return 0;

    return completedCount / relevant;
  }

  List<TaskModel> get filteredTasks {
    final query = searchQuery.trim().toLowerCase();

    return tasks.where((task) {
      final matchesSearch = task.title.toLowerCase().contains(query);

      final matchesFilter = switch (filter) {
        'all' => true,
        'overdue' => task.isOverdue,
        _ => task.status == filter,
      };

      return matchesSearch && matchesFilter;
    }).toList();
  }

  List<TaskModel> tasksForGoal(String goalId) {
    return tasks.where((task) => task.goalId == goalId).toList();
  }

  double goalProgress(String goalId) {
    final linkedTasks = tasksForGoal(
      goalId,
    ).where((task) => !task.isCancelled).toList();

    if (linkedTasks.isEmpty) return 0;

    final completed = linkedTasks.where((task) => task.isCompleted).length;

    return completed / linkedTasks.length;
  }

  String? activityName(String? id) {
    if (id == null) return null;

    for (final activity in activities) {
      if (activity.id == id) return activity.name;
    }

    return null;
  }

  String? goalName(String? id) {
    if (id == null) return null;

    for (final goal in goals) {
      if (goal.id == id) return goal.title;
    }

    return null;
  }

  TasksState copyWith({
    List<TaskModel>? tasks,
    List<GoalModel>? goals,
    List<ActivityModel>? activities,
    bool? isLoading,
    bool? isSaving,
    bool? isReady,
    String? filter,
    String? searchQuery,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TasksState(
      tasks: tasks ?? this.tasks,
      goals: goals ?? this.goals,
      activities: activities ?? this.activities,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isReady: isReady ?? this.isReady,
      filter: filter ?? this.filter,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    tasks,
    goals,
    activities,
    isLoading,
    isSaving,
    isReady,
    filter,
    searchQuery,
    errorMessage,
  ];
}
