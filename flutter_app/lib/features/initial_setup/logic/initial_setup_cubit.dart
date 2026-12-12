import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/user/initial_setup_request.dart';
import '../../../core/data/repositories/user/user_repository.dart';

import 'initial_setup_state.dart';

class InitialSetupCubit extends Cubit<InitialSetupState> {
  InitialSetupCubit(this._repository) : super(const InitialSetupState());

  final UserRepository _repository;

  bool get _isLocked => state.isLoading || state.status == SetupStatus.success;

  void updateFirstName(String value) {
    if (_isLocked) return;
    emit(state.copyWith(firstName: value));
  }

  void updateLastName(String value) {
    if (_isLocked) return;
    emit(state.copyWith(lastName: value));
  }

  void updateProductiveMinutes(int value) {
    if (_isLocked) return;
    emit(state.copyWith(productiveMinutes: value));
  }

  void updateFocusMinutes(int value) {
    if (_isLocked) return;
    emit(state.copyWith(focusMinutes: value));
  }

  void updateBreakMinutes(int value) {
    if (_isLocked) return;
    emit(state.copyWith(breakMinutes: value));
  }

  void updateBufferMinutes(int value) {
    if (_isLocked) return;
    emit(state.copyWith(bufferMinutes: value));
  }

  void updateEnergyPeriod(String value) {
    if (_isLocked) return;
    emit(state.copyWith(energyPeriod: value));
  }

  void updateAiPlanning(bool value) {
    if (_isLocked) return;

    emit(
      state.copyWith(
        aiPlanningEnabled: value,
        autoAdaptationEnabled: value && state.autoAdaptationEnabled,
      ),
    );
  }

  void updateAutoAdaptation(bool value) {
    if (_isLocked || !state.aiPlanningEnabled) return;

    emit(state.copyWith(autoAdaptationEnabled: value));
  }

  void updateNotifications(bool value) {
    if (_isLocked) return;

    emit(state.copyWith(notificationsEnabled: value));
  }

  void updateTimezone(String value) {
    if (_isLocked) return;

    emit(state.copyWith(timezone: value));
  }

  void nextStep() {
    if (_isLocked) return;

    if (state.currentStep == 0 && !state.isProfileValid) {
      emit(
        state.copyWith(errorMessage: 'Please enter your first and last name.'),
      );

      return;
    }

    if (!state.isLastStep) {
      emit(
        state.copyWith(
          currentStep: state.currentStep + 1,
          status: SetupStatus.initial,
        ),
      );
    }
  }

  void previousStep() {
    if (_isLocked || state.currentStep == 0) return;

    emit(
      state.copyWith(
        currentStep: state.currentStep - 1,
        status: SetupStatus.initial,
      ),
    );
  }

  Future<void> completeSetup() async {
    if (_isLocked || !state.isLastStep) return;

    if (!state.isProfileValid) {
      emit(
        state.copyWith(
          currentStep: 0,
          errorMessage: 'Please complete your profile.',
        ),
      );

      return;
    }

    final request = InitialSetupRequest(
      profile: SetupProfile(
        firstName: state.firstName.trim(),
        lastName: state.lastName.trim(),
      ),
      preferences: SetupPreferences(
        timezone: state.timezone,
        notificationsEnabled: state.notificationsEnabled,
      ),
      planningPreferences: SetupPlanningPreferences(
        preferredFocusMinutes: state.focusMinutes,
        preferredBreakMinutes: state.breakMinutes,
        dailyProductiveMinutes: state.productiveMinutes,
        planningBufferMinutes: state.bufferMinutes,
        preferredEnergyPeriod: state.energyPeriod,
        aiPlanningEnabled: state.aiPlanningEnabled,
        autoAdaptationEnabled: state.autoAdaptationEnabled,
      ),
    );

    emit(state.copyWith(status: SetupStatus.loading));

    try {
      // Check first in case setup was saved during an earlier
      // attempt but the response was interrupted.
      final alreadyCompleted = await _repository.isSetupCompleted();

      if (isClosed) return;

      if (!alreadyCompleted) {
        await _repository.completeSetup(request);
      }

      if (isClosed) return;

      final completed =
          alreadyCompleted || await _repository.isSetupCompleted();

      if (isClosed) return;

      if (!completed) {
        emit(
          state.copyWith(
            status: SetupStatus.failure,
            errorMessage: 'Setup could not be confirmed. Try again.',
          ),
        );

        return;
      }

      emit(state.copyWith(status: SetupStatus.success));
    } on DioException catch (error) {
      if (isClosed) return;

      final message = switch (error.response?.statusCode) {
        401 => 'Your session has expired. Please sign in again.',
        403 => 'You are not authorized to complete setup.',
        422 => 'Please check your setup information.',
        429 => 'Too many requests. Please try again later.',
        _ => 'Unable to save your preferences. Please try again.',
      };

      emit(state.copyWith(status: SetupStatus.failure, errorMessage: message));
    } catch (_) {
      if (isClosed) return;

      emit(
        state.copyWith(
          status: SetupStatus.failure,
          errorMessage: 'Something went wrong. Please try again.',
        ),
      );
    }
  }
}
