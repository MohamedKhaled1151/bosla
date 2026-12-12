import 'package:equatable/equatable.dart';

import '../../../core/data/models/category/category_model.dart';

class CategoriesState extends Equatable {
  const CategoriesState({
    this.categories = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.showArchived = false,
    this.errorMessage,
  });

  final List<CategoryModel> categories;

  final bool isLoading;
  final bool isSaving;
  final bool showArchived;
  final String? errorMessage;

  List<CategoryModel> get visibleCategories {
    return categories.where((category) {
      return category.isArchived == showArchived;
    }).toList();
  }

  CategoriesState copyWith({
    List<CategoryModel>? categories,
    bool? isLoading,
    bool? isSaving,
    bool? showArchived,
    String? errorMessage,
  }) {
    return CategoriesState(
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      showArchived: showArchived ?? this.showArchived,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    categories,
    isLoading,
    isSaving,
    showArchived,
    errorMessage,
  ];
}
