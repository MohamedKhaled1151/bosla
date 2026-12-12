import 'package:dio/dio.dart';

import '../../../models/category/category_model.dart';

class CategoryApiService {
  CategoryApiService(this._dio);

  final Dio _dio;

  static const _endpoint = '/categories';

  Future<List<CategoryModel>> getCategories() async {
    final categories = <CategoryModel>[];

    const limit = 100;
    var offset = 0;

    while (true) {
      final response = await _dio.get<List<dynamic>>(
        _endpoint,
        queryParameters: {'limit': limit, 'offset': offset},
      );

      final data = response.data;

      if (data == null) {
        throw StateError('Empty categories response');
      }

      categories.addAll(
        data.map(
          (item) =>
              CategoryModel.fromJson(Map<String, dynamic>.from(item as Map)),
        ),
      );

      if (data.length < limit) break;

      offset += data.length;
    }

    return categories;
  }

  Future<CategoryModel> createCategory(CategoryRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _endpoint,
      data: request.toJson(),
    );

    final data = response.data;

    if (data == null) {
      throw StateError('Empty category response');
    }

    return CategoryModel.fromJson(data);
  }

  Future<void> updateCategory(String id, CategoryRequest request) async {
    await _dio.patch('$_endpoint/$id', data: request.toJson());
  }

  Future<void> setArchived(String id, bool archived) async {
    await _dio.patch('$_endpoint/$id', data: {'is_archived': archived});
  }
}
