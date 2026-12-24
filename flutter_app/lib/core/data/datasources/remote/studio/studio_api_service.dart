import '../../../../networking/api_client.dart';

import '../../../models/studio/studio_project_model.dart';
import '../../../models/studio/studio_project_request.dart';

class StudioApiService {
  StudioApiService(this._client);

  final ApiClient _client;

  static const _endpoint = '/studio/projects';

  Future<List<StudioProjectModel>> getProjects() async {
    final response = await _client.get<List<dynamic>>(_endpoint);

    final data = response.data;

    if (data == null) {
      throw const FormatException('Invalid studio response');
    }

    return data
        .map(
          (item) => StudioProjectModel.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  Future<StudioProjectModel> getProject(String id) async {
    final response = await _client.get<Map<String, dynamic>>('$_endpoint/$id');

    return _parse(response.data);
  }

  Future<StudioProjectModel> createProject(StudioProjectRequest request) async {
    final response = await _client.post<Map<String, dynamic>>(
      _endpoint,
      data: request.toJson(),
    );

    return _parse(response.data);
  }

  Future<StudioProjectModel> updateProject(
    String id,
    Map<String, dynamic> data,
  ) async {
    final response = await _client.patch<Map<String, dynamic>>(
      '$_endpoint/$id',
      data: data,
    );

    return _parse(response.data);
  }

  StudioProjectModel _parse(Map<String, dynamic>? data) {
    if (data == null) {
      throw const FormatException('Invalid project response');
    }

    return StudioProjectModel.fromJson(data);
  }
}
