import 'package:equatable/equatable.dart';

import '../../../core/data/models/activity/activity_model.dart';
import '../../../core/data/models/focus/focus_session_model.dart';
import '../../../core/data/models/focus/presence_check_model.dart';

class FocusState extends Equatable {
  const FocusState({
    this.activities = const [],
    this.history = const [],
    this.pauses = const [],
    this.session,
    this.completedSession,
    this.presenceCheck,
    this.isLoading = true,
    this.isBusy = false,
    this.isReady = false,
    this.elapsedSeconds = 0,
    this.pausedSeconds = 0,
    this.errorMessage,
  });

  final List<ActivityModel> activities;
  final List<FocusSessionModel> history;
  final List<SessionPauseModel> pauses;

  final FocusSessionModel? session;
  final FocusSessionModel? completedSession;

  final PresenceCheckModel? presenceCheck;

  final bool isLoading;
  final bool isBusy;
  final bool isReady;

  final int elapsedSeconds;
  final int pausedSeconds;

  final String? errorMessage;

  bool get hasActiveSession => session?.isActive ?? false;

  int get remainingSeconds {
    final target = session?.targetDurationSeconds ?? 0;
    final remaining = target - elapsedSeconds;

    return remaining < 0 ? 0 : remaining;
  }

  double get progress {
    final target = session?.targetDurationSeconds ?? 0;

    if (target <= 0) return 0;

    return (elapsedSeconds / target).clamp(0.0, 1.0).toDouble();
  }

  String activityName(String id) {
    for (final activity in activities) {
      if (activity.id == id) return activity.name;
    }

    return 'Activity';
  }

  FocusState copyWith({
    List<ActivityModel>? activities,
    List<FocusSessionModel>? history,
    List<SessionPauseModel>? pauses,
    FocusSessionModel? session,
    FocusSessionModel? completedSession,
    PresenceCheckModel? presenceCheck,
    bool clearSession = false,
    bool clearCompleted = false,
    bool clearPresence = false,
    bool? isLoading,
    bool? isBusy,
    bool? isReady,
    int? elapsedSeconds,
    int? pausedSeconds,
    String? errorMessage,
    bool clearError = false,
  }) {
    return FocusState(
      activities: activities ?? this.activities,
      history: history ?? this.history,
      pauses: pauses ?? this.pauses,
      session: clearSession ? null : session ?? this.session,
      completedSession: clearCompleted
          ? null
          : completedSession ?? this.completedSession,
      presenceCheck: clearPresence ? null : presenceCheck ?? this.presenceCheck,
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      isReady: isReady ?? this.isReady,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      pausedSeconds: pausedSeconds ?? this.pausedSeconds,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    activities,
    history,
    pauses,
    session,
    completedSession,
    presenceCheck,
    isLoading,
    isBusy,
    isReady,
    elapsedSeconds,
    pausedSeconds,
    errorMessage,
  ];
}
