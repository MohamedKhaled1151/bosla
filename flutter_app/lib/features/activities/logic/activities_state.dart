import 'package:equatable/equatable.dart';

import '../../../core/data/models/activity/activity_model.dart';
import '../../../core/data/models/category/category_model.dart';

class ActivitiesState extends Equatable {
  const ActivitiesState({
    this.activities = const [],
    this.categories = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.showArchived = false,
    this.searchQuery = '',
    this.errorMessage,
  });

  final List<ActivityModel> activities;
  final List<CategoryModel> categories;

  final bool isLoading;
  final bool isSaving;
  final bool showArchived;

  final String searchQuery;
  final String? errorMessage;

  List<ActivityModel> get filteredActivities {
    final query = searchQuery.trim().toLowerCase();

    return activities.where((activity) {
      final matchesStatus = showArchived == activity.isArchived;

      final matchesQuery = activity.name.toLowerCase().contains(query);

      return matchesStatus && matchesQuery;
    }).toList();
  }

  ActivitiesState copyWith({
    List<ActivityModel>? activities,
    List<CategoryModel>? categories,
    bool? isLoading,
    bool? isSaving,
    bool? showArchived,
    String? searchQuery,
    String? errorMessage,
  }) {
    return ActivitiesState(
      activities: activities ?? this.activities,
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      showArchived: showArchived ?? this.showArchived,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    activities,
    categories,
    isLoading,
    isSaving,
    showArchived,
    searchQuery,
    errorMessage,
  ];
}
