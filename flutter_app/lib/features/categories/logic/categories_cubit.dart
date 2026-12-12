import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/category/category_model.dart';
import '../../../core/data/repositories/category/category_repository.dart';

import 'categories_state.dart';

class CategoriesCubit extends Cubit<CategoriesState> {
  CategoriesCubit(this._repository) : super(const CategoriesState());

  final CategoryRepository _repository;

  Future<void> loadCategories() async {
    if (state.isLoading || isClosed) return;

    emit(state.copyWith(isLoading: true));

    try {
      final categories = await _repository.getCategories();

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

  void toggleArchived(bool value) {
    emit(state.copyWith(showArchived: value));
  }

  Future<bool> saveCategory({
    String? id,
    required CategoryRequest request,
  }) async {
    if (state.isSaving || isClosed) return false;

    emit(state.copyWith(isSaving: true));

    try {
      if (id == null) {
        await _repository.createCategory(request);
      } else {
        await _repository.updateCategory(id, request);
      }
    } catch (_) {
      if (isClosed) return false;

      emit(
        state.copyWith(
          isSaving: false,
          errorMessage: 'Unable to save category.',
        ),
      );

      return false;
    }

    if (isClosed) return false;

    emit(state.copyWith(isSaving: false));

    await loadCategories();

    return true;
  }

  Future<void> setArchived(String id, bool value) async {
    if (state.isSaving || isClosed) return;

    emit(state.copyWith(isSaving: true));

    try {
      await _repository.setArchived(id, value);
    } catch (_) {
      if (isClosed) return;

      emit(
        state.copyWith(
          isSaving: false,
          errorMessage: 'Unable to update category.',
        ),
      );

      return;
    }

    if (isClosed) return;

    emit(state.copyWith(isSaving: false));

    await loadCategories();
  }
}
