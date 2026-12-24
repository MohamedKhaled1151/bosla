
import 'task_request.dart';

class TaskChecklistRequest extends TaskRequest {
  const TaskChecklistRequest({
    required super.title,
    required super.checklist,
  });

  @override
  Map<String, dynamic> toJson() {
    return {
      'checklist': checklist,
    };
  }
}