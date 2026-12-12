import 'package:equatable/equatable.dart';

import '../../../core/data/models/onboarding/onboarding_goal.dart';

class OnboardingState extends Equatable {
  const OnboardingState({
    this.currentPage = 0,
    this.selectedGoals = const {},
    this.isSaving = false,
    this.isCompleted = false,
    this.errorMessage,
  });

  static const int totalPages = 4;

  final int currentPage;

  final Set<OnboardingGoal> selectedGoals;

  final bool isSaving;

  final bool isCompleted;

  final String? errorMessage;

  bool get isFirstPage => currentPage == 0;

  bool get isLastPage => currentPage == totalPages - 1;

  bool get hasSelectedGoals => selectedGoals.isNotEmpty;

  bool get canContinue => !isSaving && (!isLastPage || hasSelectedGoals);

  OnboardingState copyWith({
    int? currentPage,
    Set<OnboardingGoal>? selectedGoals,
    bool? isSaving,
    bool? isCompleted,
    String? errorMessage,
  }) {
    return OnboardingState(
      currentPage: currentPage ?? this.currentPage,
      selectedGoals: selectedGoals == null
          ? this.selectedGoals
          : Set.unmodifiable(selectedGoals),
      isSaving: isSaving ?? this.isSaving,
      isCompleted: isCompleted ?? this.isCompleted,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    currentPage,
    selectedGoals,
    isSaving,
    isCompleted,
    errorMessage,
  ];
}
