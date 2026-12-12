import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/onboarding/onboarding_goal.dart';
import '../../../core/storage/preferences_service.dart';

import 'onboarding_state.dart';

class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit(this._preferences)
    : super(
        OnboardingState(
          selectedGoals: Set.unmodifiable(
            OnboardingGoal.values.where(
              (goal) => _preferences.onboardingGoals.contains(goal.name),
            ),
          ),
        ),
      );

  final PreferencesService _preferences;

  void nextPage() {
    if (state.isLastPage || state.isSaving) return;

    emit(state.copyWith(currentPage: state.currentPage + 1));
  }

  void previousPage() {
    if (state.isFirstPage || state.isSaving) return;

    emit(state.copyWith(currentPage: state.currentPage - 1));
  }

  void skipIntroduction() {
    if (state.isSaving) return;

    emit(state.copyWith(currentPage: OnboardingState.totalPages - 1));
  }

  void toggleGoal(OnboardingGoal goal) {
    if (state.isSaving || state.isCompleted) return;

    final goals = Set<OnboardingGoal>.from(state.selectedGoals);

    if (goals.contains(goal)) {
      goals.remove(goal);
    } else {
      goals.add(goal);
    }

    emit(state.copyWith(selectedGoals: goals));
  }

  Future<void> completeOnboarding() async {
    if (!state.isLastPage ||
        !state.hasSelectedGoals ||
        state.isSaving ||
        state.isCompleted) {
      return;
    }

    emit(state.copyWith(isSaving: true));

    try {
      final goals = state.selectedGoals.map((goal) => goal.name).toList();

      final goalsSaved = await _preferences.saveOnboardingGoals(goals);

      if (!goalsSaved) {
        throw StateError('Unable to save selected goals.');
      }

      final completed = await _preferences.completeOnboarding();

      if (!completed) {
        throw StateError('Unable to complete onboarding.');
      }

      if (isClosed) return;

      emit(state.copyWith(isSaving: false, isCompleted: true));
    } catch (_) {
      if (isClosed) return;

      emit(
        state.copyWith(
          isSaving: false,
          errorMessage: 'Unable to save your preferences. Try again.',
        ),
      );
    }
  }
}
