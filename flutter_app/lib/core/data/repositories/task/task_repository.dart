import '../../datasources/remote/task/task_api_service.dart';
import '../../models/task/task_model.dart';
import '../../models/task/task_request.dart';

class TaskRepository {
  TaskRepository(this._apiService);

  final TaskApiService _apiService;

  Future<List<TaskModel>> getTasks() {
    return _apiService.getTasks();
  }

  Future<TaskModel> getTask(String id) {
    return _apiService.getTask(id);
  }

  Future<TaskModel> createTask(TaskRequest request) {
    return _apiService.createTask(request);
  }

  Future<TaskModel> updateTask(String id, TaskRequest request) {
    return _apiService.updateTask(id, request);
  }

  Future<TaskModel> updateStatus(String id, String status) {
    return _apiService.updateStatus(id, status);
  }

  Future<void> deleteTask(String id) {
    return _apiService.deleteTask(id);
  }
}
