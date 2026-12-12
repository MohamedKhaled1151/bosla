import '../../datasources/remote/category/category_api_service.dart';
import '../../models/category/category_model.dart';

class CategoryRepository {
  CategoryRepository(this._apiService);

  final CategoryApiService _apiService;

  Future<List<CategoryModel>> getCategories() {
    return _apiService.getCategories();
  }

  Future<CategoryModel> createCategory(CategoryRequest request) {
    return _apiService.createCategory(request);
  }

  Future<void> updateCategory(String id, CategoryRequest request) {
    return _apiService.updateCategory(id, request);
  }

  Future<void> setArchived(String id, bool archived) {
    return _apiService.setArchived(id, archived);
  }
}
