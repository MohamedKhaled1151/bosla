import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/settings/settings_model.dart';
import '../../../core/data/repositories/settings/settings_repository.dart';

import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._repository) : super(const SettingsState());

  final SettingsRepository _repository;

  bool _initializing = false;

  Future<void> initialize() async {
    if (isClosed || _initializing || state.isSaving) {
      return;
    }

    _initializing = true;

    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      final result = await (
        _repository.getSettings(),
        _repository.getProfile(),
        _repository.getAccount(),
      ).wait;

      if (isClosed) return;

      emit(
        state.copyWith(
          settings: result.$1,
          profile: result.$2,
          account: result.$3,
          isLoading: false,
        ),
      );
    } catch (error) {
      if (isClosed) return;

      emit(state.copyWith(isLoading: false, errorMessage: _message(error)));
    } finally {
      _initializing = false;
    }
  }

  Future<bool> savePreferences(SettingsModel settings) {
    return _execute(() async {
      final result = await _repository.savePreferences(settings);

      if (!isClosed) {
        emit(state.copyWith(settings: result));
      }
    });
  }

  Future<bool> savePlanningPreferences(SettingsModel settings) {
    return _execute(() async {
      final result = await _repository.savePlanningPreferences(settings);

      if (!isClosed) {
        emit(state.copyWith(settings: result));
      }
    });
  }

  Future<bool> updateProfile({
    required String firstName,
    required String lastName,
  }) {
    return _execute(() async {
      final result = await _repository.updateProfile({
        'first_name': firstName.trim(),
        'last_name': lastName.trim(),
      });

      if (!isClosed) {
        emit(state.copyWith(profile: result));
      }
    });
  }

  Future<bool> _execute(Future<void> Function() operation) async {
    if (isClosed || state.isBusy) return false;

    emit(state.copyWith(isSaving: true, clearError: true));

    try {
      await operation();

      return !isClosed;
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(errorMessage: _message(error)));
      }

      return false;
    } finally {
      if (!isClosed) {
        emit(state.copyWith(isSaving: false));
      }
    }
  }

  String _message(Object error) {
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
    }

    return 'Unable to synchronize your settings.';
  }
}
