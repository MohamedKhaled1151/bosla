import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/planner/plan_model.dart';
import '../../../core/data/models/planner/plan_item_model.dart';
import '../../../core/data/models/planner/plan_request.dart';
import '../../../core/data/models/planner/plan_item_request.dart';

import '../../../core/data/repositories/planner/planner_repository.dart';
import '../../../core/data/repositories/ai/ai_repository.dart';
import '../../../core/data/repositories/activity/activity_repository.dart';
import '../../../core/data/repositories/task/task_repository.dart';

import 'planner_state.dart';

class PlannerCubit extends Cubit<PlannerState> {
  PlannerCubit(
    this._repository,
    this._aiRepository,
    this._activityRepository,
    this._taskRepository,
  ) : super(PlannerState(selectedDate: DateTime.now()));

  final PlannerRepository _repository;
  final AiRepository _aiRepository;
  final ActivityRepository _activityRepository;
  final TaskRepository _taskRepository;

  bool _initializing = false;

  bool get _blocked => isClosed || state.isBusy || !state.isReady;

  Future<void> initialize() async {
    if (isClosed || _initializing || state.isSaving || state.isGenerating) {
      return;
    }

    _initializing = true;

    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      final results = await (
        _repository.getPlans(),
        _repository.getPlanItems(),
        _activityRepository.getActivities(),
        _taskRepository.getTasks(),
      ).wait;

      if (isClosed) return;

      emit(
        state.copyWith(
          plans: results.$1,
          items: results.$2,
          activities: results.$3,
          tasks: results.$4,
          isLoading: false,
          isReady: true,
        ),
      );

      _selectMatchingPlan();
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

  void selectDate(DateTime date) {
    if (isClosed || state.isBusy) return;

    emit(state.copyWith(selectedDate: date, clearSelectedPlan: true));

    _selectMatchingPlan();
  }

  void changeView(String value) {
    if (isClosed || state.isBusy) return;

    emit(state.copyWith(viewMode: value, clearSelectedPlan: true));

    _selectMatchingPlan();
  }

  void selectPlan(PlanModel plan) {
    if (isClosed || state.isBusy) return;

    emit(
      state.copyWith(
        selectedPlanId: plan.id,
        selectedDate: plan.startDate,
        viewMode: plan.planType,
      ),
    );
  }

  void _selectMatchingPlan() {
    if (isClosed) return;

    final plans = state.visiblePlans;

    if (plans.any((plan) => plan.id == state.selectedPlanId)) {
      return;
    }

    final available = plans
        .where((plan) => plan.status != 'cancelled')
        .toList();

    final active = available.where((plan) => plan.isActive).toList();

    final selected = active.isNotEmpty
        ? active.first
        : available.isNotEmpty
        ? available.first
        : plans.isNotEmpty
        ? plans.first
        : null;

    emit(
      state.copyWith(
        selectedPlanId: selected?.id,
        clearSelectedPlan: selected == null,
      ),
    );
  }

  Future<PlanModel?> savePlan({
    String? id,
    required PlanRequest request,
  }) async {
    PlanModel? result;

    final success = await _execute(() async {
      result = id == null
          ? await _repository.createPlan(request)
          : await _repository.updatePlan(id, request);

      _upsertPlan(result!);

      if (isClosed) return;

      emit(
        state.copyWith(
          selectedPlanId: result!.id,
          selectedDate: result!.startDate,
          viewMode: result!.planType,
        ),
      );
    });

    return success ? result : null;
  }

  Future<bool> setPlanStatus(String id, String status) {
    return _execute(() async {
      final plan = await _repository.updatePlanStatus(id, status);

      _upsertPlan(plan);
    });
  }

  Future<bool> deletePlan(String id) {
    return _execute(() async {
      if (state.itemsForPlan(id).isNotEmpty) {
        throw StateError('Remove scheduled items before deleting this plan.');
      }

      await _repository.deletePlan(id);

      if (isClosed) return;

      emit(
        state.copyWith(
          plans: state.plans.where((plan) => plan.id != id).toList(),
          clearSelectedPlan: state.selectedPlanId == id,
        ),
      );

      _selectMatchingPlan();
    });
  }

  Future<bool> saveItem({String? id, required PlanItemRequest request}) {
    return _execute(() async {
      if (!request.scheduledEnd.isAfter(request.scheduledStart)) {
        throw StateError('End time must be after start time.');
      }

      final plan = state.plans.firstWhere((item) => item.id == request.planId);

      if (!plan.containsDate(request.scheduledStart) ||
          !plan.containsDate(
            request.scheduledEnd.subtract(const Duration(microseconds: 1)),
          )) {
        throw StateError('The time block must be within the plan dates.');
      }

      final conflict = state.items.any((item) {
        if (item.id == id ||
            item.planId != request.planId ||
            item.isCancelled ||
            item.isSkipped) {
          return false;
        }

        return request.scheduledStart.isBefore(item.scheduledEnd) &&
            request.scheduledEnd.isAfter(item.scheduledStart);
      });

      if (conflict) {
        throw StateError('This time block overlaps another scheduled item.');
      }

      final item = id == null
          ? await _repository.createPlanItem(request)
          : await _repository.updatePlanItem(id, request);

      _upsertItem(item);
    });
  }

  Future<bool> setItemStatus(String id, String status) {
    return _execute(() async {
      final item = await _repository.updateItemStatus(id, status);

      _upsertItem(item);
    });
  }

  Future<bool> deleteItem(String id) {
    return _execute(() async {
      await _repository.deletePlanItem(id);

      if (isClosed) return;

      emit(
        state.copyWith(
          items: state.items.where((item) => item.id != id).toList(),
        ),
      );
    });
  }

  Future<bool> generateAiPlan({
    required DateTime startDate,
    required String planType,
  }) async {
    if (_blocked) return false;

    emit(state.copyWith(isGenerating: true, clearError: true));

    final previousIds = state.plans.map((plan) => plan.id).toSet();

    try {
      await _aiRepository.generatePlan(
        startDate: startDate,
        planType: planType,
      );

      final results = await (
        _repository.getPlans(),
        _repository.getPlanItems(),
      ).wait;

      if (isClosed) return false;

      final newPlans = results.$1
          .where(
            (plan) =>
                !previousIds.contains(plan.id) &&
                plan.planType == planType &&
                plan.containsDate(startDate),
          )
          .toList();

      emit(
        state.copyWith(
          plans: results.$1,
          items: results.$2,
          selectedDate: startDate,
          viewMode: planType,
          clearSelectedPlan: true,
        ),
      );

      if (newPlans.length == 1) {
        emit(state.copyWith(selectedPlanId: newPlans.first.id));
      } else {
        _selectMatchingPlan();
      }

      if (newPlans.isEmpty) {
        emit(
          state.copyWith(
            errorMessage:
                'Generation request succeeded, but no new saved plan was found. Refresh before trying again.',
          ),
        );

        return false;
      }

      return true;
    } catch (error) {
      if (isClosed) return false;

      emit(state.copyWith(errorMessage: _getError(error)));

      return false;
    } finally {
      if (!isClosed) {
        emit(state.copyWith(isGenerating: false));
      }
    }
  }

  void _upsertPlan(PlanModel plan) {
    if (isClosed) return;

    emit(
      state.copyWith(
        plans: [plan, ...state.plans.where((item) => item.id != plan.id)],
      ),
    );
  }

  void _upsertItem(PlanItemModel item) {
    if (isClosed) return;

    emit(
      state.copyWith(
        items: [item, ...state.items.where((old) => old.id != item.id)],
      ),
    );
  }

  Future<bool> _execute(Future<void> Function() action) async {
    if (_blocked) return false;

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await action();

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

      if (error.type == DioExceptionType.receiveTimeout) {
        return 'Request timed out. Refresh before retrying.';
      }

      return 'Unable to connect to Bosla.';
    }

    if (error is FormatException) {
      return 'Unexpected planner response from server.';
    }

    return 'Unable to synchronize your plan.';
  }
}
