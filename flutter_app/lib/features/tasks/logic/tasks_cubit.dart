import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/task/task_model.dart';
import '../../../core/data/models/task/task_request.dart';

import '../../../core/data/models/goal/goal_model.dart';
import '../../../core/data/models/goal/goal_request.dart';

import '../../../core/data/repositories/task/task_repository.dart';
import '../../../core/data/repositories/goal/goal_repository.dart';
import '../../../core/data/repositories/activity/activity_repository.dart';

import 'tasks_state.dart';

class TasksCubit extends Cubit<TasksState> {
  TasksCubit(
    this._taskRepository,
    this._goalRepository,
    this._activityRepository,
  ) : super(const TasksState());

  final TaskRepository _taskRepository;
  final GoalRepository _goalRepository;
  final ActivityRepository _activityRepository;

  bool _initializing = false;

  bool get _blocked =>
      isClosed || state.isLoading || state.isSaving || !state.isReady;

  // ==================================================
  // Load Data
  // ==================================================

  Future<void> initialize() async {
    if (isClosed || _initializing || state.isSaving) {
      return;
    }

    _initializing = true;

    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      final results = await (
        _taskRepository.getTasks(),
        _goalRepository.getGoals(),
        _activityRepository.getActivities(),
      ).wait;

      if (isClosed) return;

      emit(
        state.copyWith(
          tasks: results.$1,
          goals: results.$2,
          activities: results.$3,
          isLoading: false,
          isReady: true,
        ),
      );
    } catch (error) {
      if (isClosed) return;

      emit(
        state.copyWith(
          isLoading: false,
          isReady: false,
          errorMessage: _getError(error),
        ),
      );
    } finally {
      _initializing = false;
    }
  }

  // ==================================================
  // Search & Filters
  // ==================================================

  void search(String query) {
    if (isClosed) return;

    emit(state.copyWith(searchQuery: query));
  }

  void setFilter(String filter) {
    if (isClosed) return;

    emit(state.copyWith(filter: filter));
  }

  // ==================================================
  // Tasks Management
  // ==================================================

  Future<bool> saveTask({String? id, required TaskRequest request}) {
    return _execute(() async {
      final task = id == null
          ? await _taskRepository.createTask(request)
          : await _taskRepository.updateTask(id, request);

      _upsertTask(task);
    });
  }

  Future<bool> setTaskStatus(String id, String status) {
    return _execute(() async {
      final task = await _taskRepository.updateStatus(id, status);

      _upsertTask(task);
    });
  }

  Future<bool> toggleTaskCompleted(TaskModel task) {
    return setTaskStatus(task.id, task.isCompleted ? 'pending' : 'completed');
  }

  Future<bool> deleteTask(String id) {
    return _execute(() async {
      await _taskRepository.deleteTask(id);

      if (isClosed) return;

      emit(
        state.copyWith(
          tasks: state.tasks.where((item) => item.id != id).toList(),
        ),
      );
    });
  }

  // ==================================================
  // Goals Management
  // ==================================================

  Future<GoalModel?> saveGoal({
    String? id,
    required GoalRequest request,
  }) async {
    GoalModel? savedGoal;

    final success = await _execute(() async {
      final goal = id == null
          ? await _goalRepository.createGoal(request)
          : await _goalRepository.updateGoal(id, request);

      savedGoal = goal;

      _upsertGoal(goal);
    });

    return success ? savedGoal : null;
  }

  Future<bool> setGoalStatus(String id, String status) {
    return _execute(() async {
      final goal = await _goalRepository.updateStatus(id, status);

      _upsertGoal(goal);
    });
  }

  // ==================================================
  // Delete Goal & Linked Tasks
  // ==================================================

  Future<bool> deleteGoal(String id) {
    return _execute(() async {
      await _goalRepository.deleteGoal(id);

      if (isClosed) return;

      final updatedGoals = state.goals.where((goal) => goal.id != id).toList();

      final updatedTasks = state.tasks
          .where((task) => task.goalId != id)
          .toList();

      emit(
        state.copyWith(
          goals: updatedGoals,
          tasks: updatedTasks,
          clearError: true,
        ),
      );
    });
  }

  // ==================================================
  // Update Local Task State
  // ==================================================

  void _upsertTask(TaskModel task) {
    if (isClosed) return;

    final tasks = [...state.tasks];

    final index = tasks.indexWhere((item) => item.id == task.id);

    if (index == -1) {
      tasks.insert(0, task);
    } else {
      tasks[index] = task;
    }

    emit(state.copyWith(tasks: tasks));
  }

  // ==================================================
  // Update Local Goal State
  // ==================================================

  void _upsertGoal(GoalModel goal) {
    if (isClosed) return;

    final goals = [...state.goals];

    final index = goals.indexWhere((item) => item.id == goal.id);

    if (index == -1) {
      goals.insert(0, goal);
    } else {
      goals[index] = goal;
    }

    emit(state.copyWith(goals: goals));
  }

  // ==================================================
  // Request Execution
  // ==================================================

  Future<bool> _execute(Future<void> Function() operation) async {
    if (_blocked) return false;

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await operation();

      return !isClosed;
    } catch (error) {
      if (isClosed) return false;

      emit(state.copyWith(errorMessage: _getError(error)));

      return false;
    } finally {
      if (!isClosed) {
        emit(state.copyWith(isSaving: false));
      }
    }
  }

  // ==================================================
  // Error Handling
  // ==================================================

  String _getError(Object error) {
    if (error is StateError) {
      return error.message;
    }

    if (error is DioException) {
      final data = error.response?.data;

      if (data is Map) {
        final details = data['error'];

        if (details is Map && details['message'] is String) {
          return details['message'] as String;
        }

        if (data['detail'] is String) {
          return data['detail'] as String;
        }
      }

      if (error.response?.statusCode == 404) {
        return 'The requested item was not found.';
      }

      if (error.response?.statusCode == 409) {
        return 'This operation conflicts with existing data.';
      }

      if (error.response?.statusCode == 422) {
        return 'Please check the entered information.';
      }

      if (error.response?.statusCode == 500) {
        return 'An unexpected server error occurred.';
      }

      return 'Unable to connect to Bosla.';
    }

    return 'Unable to synchronize your data.';
  }
}
