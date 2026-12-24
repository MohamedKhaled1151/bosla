import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/studio/studio_project_model.dart';
import '../../../core/data/models/studio/studio_project_request.dart';

import '../../../core/data/repositories/activity/activity_repository.dart';
import '../../../core/data/repositories/studio/studio_repository.dart';

import 'studio_state.dart';

class StudioCubit extends Cubit<StudioState> {
  StudioCubit(
      this._repository,
      this._activityRepository,
      ) : super(const StudioState());

  final StudioRepository _repository;
  final ActivityRepository _activityRepository;

  bool _loading = false;

  Future<void> load() async {
    if (_loading || state.isSaving || isClosed) return;

    _loading = true;

    emit(
      state.copyWith(
        isLoading: true,
        clearFailure: true,
      ),
    );

    try {
      final projects = await _repository.getProjects();

      final activities =
      await _activityRepository.getActivities();

      if (isClosed) return;

      emit(
        state.copyWith(
          projects: List.unmodifiable(projects),
          activities: List.unmodifiable(activities),
          isLoading: false,
          clearFailure: true,
        ),
      );
    } catch (_) {
      if (isClosed) return;

      emit(
        state.copyWith(
          isLoading: false,
          failure: StudioFailure.load,
        ),
      );
    } finally {
      _loading = false;
    }
  }

  Future<bool> createProject(
      StudioProjectRequest request,
      ) {
    return _save(
          () => _repository.createProject(request),
    );
  }

  Future<bool> updatePayment({
    required String id,
    required int paidMinor,
  }) {
    return _save(
          () => _repository.updatePayment(
        id: id,
        paidMinor: paidMinor,
      ),
    );
  }

  Future<bool> updateDetails({
    required String id,
    required String name,
    required String clientName,
  }) {
    return _save(
          () => _repository.updateDetails(
        id: id,
        name: name,
        clientName: clientName,
      ),
    );
  }

  Future<bool> setArchived({
    required String id,
    required bool archived,
  }) {
    return _save(
          () => _repository.setArchived(
        id: id,
        archived: archived,
      ),
    );
  }

  Future<bool> _save(
      Future<StudioProjectModel> Function() action,
      ) async {
    if (isClosed || state.isSaving || _loading) {
      return false;
    }

    emit(
      state.copyWith(
        isSaving: true,
        clearFailure: true,
      ),
    );

    try {
      final project = await action();

      if (isClosed) return false;

      final projects = [
        project,
        ...state.projects.where(
              (item) => item.id != project.id,
        ),
      ];

      emit(
        state.copyWith(
          projects: List.unmodifiable(projects),
          isSaving: false,
          clearFailure: true,
        ),
      );

      return true;
    } catch (error) {
      if (isClosed) return false;

      final conflict = error is DioException &&
          error.response?.statusCode == 409;

      emit(
        state.copyWith(
          isSaving: false,
          failure: conflict
              ? StudioFailure.conflict
              : StudioFailure.save,
        ),
      );

      return false;
    }
  }
}