import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/activity/activity_model.dart';
import '../../../core/data/models/category/category_model.dart';

import '../../../core/data/repositories/activity/activity_repository.dart';
import '../../../core/data/repositories/category/category_repository.dart';

import 'activities_state.dart';

class ActivitiesCubit extends Cubit<ActivitiesState> {
  ActivitiesCubit(this._activityRepository, this._categoryRepository)
    : super(const ActivitiesState());

  final ActivityRepository _activityRepository;
  final CategoryRepository _categoryRepository;

  // Load Activities & Categories

  Future<void> loadActivities() async {
    if (state.isLoading || isClosed) return;

    emit(state.copyWith(isLoading: true));

    try {
      final activities = await _activityRepository.getActivities();

      if (isClosed) return;

      emit(state.copyWith(activities: activities));

      final categories = await _categoryRepository.getCategories();

      if (isClosed) return;

      emit(state.copyWith(categories: categories, isLoading: false));
    } catch (_) {
      if (isClosed) return;

      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Unable to load activities or categories.',
        ),
      );
    }
  }

  // Refresh Categories

  Future<void> loadCategories() async {
    if (isClosed || state.isLoading || state.isSaving) {
      return;
    }

    emit(state.copyWith(isLoading: true));

    try {
      final categories = await _categoryRepository.getCategories();

      if (isClosed) return;

      emit(state.copyWith(categories: categories, isLoading: false));
    } catch (_) {
      if (isClosed) return;

      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Unable to load categories.',
        ),
      );
    }
  }

  // Create Category From Activity Editor

  Future<CategoryModel?> createCategory(CategoryRequest request) async {
    if (state.isSaving || state.isLoading || isClosed) {
      return null;
    }

    emit(state.copyWith(isSaving: true));

    try {
      final category = await _categoryRepository.createCategory(request);

      if (isClosed) return null;

      final categories = [
        ...state.categories.where((item) => item.id != category.id),
        category,
      ];

      emit(state.copyWith(categories: categories, isSaving: false));

      return category;
    } catch (_) {
      if (isClosed) return null;

      emit(
        state.copyWith(
          isSaving: false,
          errorMessage: 'Unable to create category.',
        ),
      );

      return null;
    }
  }

  // Search Activities

  void search(String query) {
    if (isClosed) return;

    emit(state.copyWith(searchQuery: query));
  }

  // Archived Activities

  void toggleArchived(bool value) {
    if (isClosed) return;

    emit(state.copyWith(showArchived: value));
  }

  // Create or Update Activity

  Future<bool> saveActivity({
    String? id,
    required ActivityRequest request,
  }) async {
    if (state.isSaving || state.isLoading || isClosed) {
      return false;
    }

    emit(state.copyWith(isSaving: true));

    try {
      if (id == null) {
        await _activityRepository.createActivity(request);
      } else {
        await _activityRepository.updateActivity(id, request);
      }
    } catch (_) {
      if (isClosed) return false;

      emit(
        state.copyWith(
          isSaving: false,
          errorMessage: 'Unable to save activity.',
        ),
      );

      return false;
    }

    if (isClosed) return false;

    await loadActivities();

    if (isClosed) return false;

    emit(state.copyWith(isSaving: false, errorMessage: state.errorMessage));

    return true;
  }

  // Archive or Restore Activity

  Future<void> setArchived(String id, bool value) async {
    if (state.isSaving || state.isLoading || isClosed) {
      return;
    }

    emit(state.copyWith(isSaving: true));

    try {
      await _activityRepository.setArchived(id, value);
    } catch (_) {
      if (isClosed) return;

      emit(
        state.copyWith(
          isSaving: false,
          errorMessage: 'Unable to update activity.',
        ),
      );

      return;
    }

    if (isClosed) return;

    await loadActivities();

    if (isClosed) return;

    emit(state.copyWith(isSaving: false, errorMessage: state.errorMessage));
  }
}
