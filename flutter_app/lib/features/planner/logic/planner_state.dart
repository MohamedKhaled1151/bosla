import 'package:equatable/equatable.dart';

import '../../../core/data/models/planner/plan_model.dart';
import '../../../core/data/models/planner/plan_item_model.dart';

import '../../../core/data/models/activity/activity_model.dart';
import '../../../core/data/models/task/task_model.dart';

class PlannerState extends Equatable {
  const PlannerState({
    required this.selectedDate,
    this.plans = const [],
    this.items = const [],
    this.activities = const [],
    this.tasks = const [],
    this.selectedPlanId,
    this.viewMode = 'daily',
    this.isLoading = true,
    this.isSaving = false,
    this.isGenerating = false,
    this.isReady = false,
    this.errorMessage,
  });

  final DateTime selectedDate;

  final List<PlanModel> plans;
  final List<PlanItemModel> items;

  final List<ActivityModel> activities;
  final List<TaskModel> tasks;

  final String? selectedPlanId;
  final String viewMode;

  final bool isLoading;
  final bool isSaving;
  final bool isGenerating;
  final bool isReady;

  final String? errorMessage;

  bool get isBusy =>
      isLoading || isSaving || isGenerating;

  PlanModel? get selectedPlan {
    for (final plan in plans) {
      if (plan.id == selectedPlanId) {
        return plan;
      }
    }

    return null;
  }

  List<PlanModel> get visiblePlans {
    return plans.where((plan) {
      return plan.planType == viewMode &&
          plan.containsDate(selectedDate);
    }).toList();
  }

  List<PlanItemModel> itemsForPlan(String planId) {
    final result = items
        .where((item) => item.planId == planId)
        .toList();

    result.sort(
          (a, b) => a.scheduledStart.compareTo(
        b.scheduledStart,
      ),
    );

    return result;
  }

  List<PlanItemModel> get visibleItems {
    if (selectedPlanId == null) return [];

    final result = itemsForPlan(selectedPlanId!);

    if (viewMode != 'daily') {
      return result;
    }

    return result.where((item) {
      final date = item.scheduledStart;

      return date.year == selectedDate.year &&
          date.month == selectedDate.month &&
          date.day == selectedDate.day;
    }).toList();
  }

  // Automatically scheduled tasks

  List<TaskModel> get scheduledTasks {
    final linkedIds = visibleItems
        .where(
          (item) =>
      !item.isCancelled &&
          !item.isSkipped &&
          item.scheduledStart.year ==
              selectedDate.year &&
          item.scheduledStart.month ==
              selectedDate.month &&
          item.scheduledStart.day ==
              selectedDate.day,
    )
        .map((item) => item.taskId)
        .whereType<String>()
        .toSet();

    final result = tasks.where((task) {
      return task.scheduledFor(selectedDate) &&
          !task.isCancelled &&
          !linkedIds.contains(task.id);
    }).toList();

    result.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }

      return (a.scheduledTime ?? '99:99').compareTo(
        b.scheduledTime ?? '99:99',
      );
    });

    return result;
  }

  int get plannedMinutes {
    return visibleItems
        .where(
          (item) =>
      !item.isCancelled && !item.isSkipped,
    )
        .fold(
      0,
          (sum, item) => sum + item.durationMinutes,
    );
  }

  int get completedCount {
    return visibleItems
        .where(
          (item) => item.isCompleted,
    )
        .length;
  }

  double get progress {
    final relevant = visibleItems
        .where(
          (item) =>
      !item.isCancelled && !item.isSkipped,
    )
        .length;

    if (relevant == 0) return 0;

    return completedCount / relevant;
  }

  PlannerState copyWith({
    DateTime? selectedDate,
    List<PlanModel>? plans,
    List<PlanItemModel>? items,
    List<ActivityModel>? activities,
    List<TaskModel>? tasks,
    String? selectedPlanId,
    bool clearSelectedPlan = false,
    String? viewMode,
    bool? isLoading,
    bool? isSaving,
    bool? isGenerating,
    bool? isReady,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PlannerState(
      selectedDate:
      selectedDate ?? this.selectedDate,

      plans: plans ?? this.plans,

      items: items ?? this.items,

      activities: activities ?? this.activities,

      tasks: tasks ?? this.tasks,

      selectedPlanId: clearSelectedPlan
          ? null
          : selectedPlanId ?? this.selectedPlanId,

      viewMode: viewMode ?? this.viewMode,

      isLoading: isLoading ?? this.isLoading,

      isSaving: isSaving ?? this.isSaving,

      isGenerating: isGenerating ?? this.isGenerating,

      isReady: isReady ?? this.isReady,

      errorMessage: clearError
          ? null
          : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    selectedDate,
    plans,
    items,
    activities,
    tasks,
    selectedPlanId,
    viewMode,
    isLoading,
    isSaving,
    isGenerating,
    isReady,
    errorMessage,
  ];
}