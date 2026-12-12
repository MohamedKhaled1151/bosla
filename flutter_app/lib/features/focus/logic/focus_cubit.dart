import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/focus/focus_session_model.dart';
import '../../../core/data/models/focus/focus_start_request.dart';
import '../../../core/data/models/focus/manual_session_request.dart';
import '../../../core/data/models/focus/presence_check_model.dart';

import '../../../core/data/repositories/activity/activity_repository.dart';
import '../../../core/data/repositories/focus/focus_repository.dart';

import 'focus_state.dart';

class FocusCubit extends Cubit<FocusState> {
  FocusCubit(this._repository, this._activityRepository)
    : super(const FocusState());

  final FocusRepository _repository;
  final ActivityRepository _activityRepository;

  Timer? _timer;

  DateTime? _nextPresenceAt;
  DateTime? _presenceRetryAt;

  bool _foreground = true;
  bool _initializing = false;

  static const presenceInterval = Duration(minutes: 15);

  bool get _blocked => isClosed || state.isBusy || state.isLoading;

  // Initialization & Recovery

  Future<void> initialize() async {
    if (isClosed || _initializing || state.isBusy) {
      return;
    }

    _initializing = true;

    emit(state.copyWith(isLoading: true, isReady: false, clearError: true));

    try {
      final session = await _repository.getActiveSession();

      if (isClosed) return;

      await _syncSession(session);

      final activities = await _activityRepository.getActivities();

      final history = await _repository.getSessions();

      if (isClosed) return;

      emit(
        state.copyWith(
          activities: activities,
          history: history,
          isLoading: false,
          isReady: true,
        ),
      );

      _startTimer();
    } catch (error) {
      if (isClosed) return;

      emit(
        state.copyWith(
          isLoading: false,
          isReady: false,
          errorMessage: _errorMessage(error),
        ),
      );
    } finally {
      _initializing = false;
    }
  }

  // Backend Synchronization

  Future<void> _syncSession(FocusSessionModel? session) async {
    if (session == null) {
      if (isClosed) return;

      _nextPresenceAt = null;
      _presenceRetryAt = null;

      final hasSummary = state.completedSession != null;

      emit(
        state.copyWith(
          clearSession: true,
          clearPresence: true,

          pauses: hasSummary ? state.pauses : const [],

          elapsedSeconds: hasSummary ? state.elapsedSeconds : 0,

          pausedSeconds: hasSummary ? state.pausedSeconds : 0,
        ),
      );

      return;
    }

    final pauses = await _repository.getPauses(session.id);

    final presence = await _repository.getPresenceChecks(session.id);

    if (isClosed) return;

    PresenceCheckModel? pending;
    DateTime? latestRequest;

    for (final check in presence) {
      if (check.isPending && pending == null) {
        pending = check;
      }

      if (latestRequest == null || check.requestedAt.isAfter(latestRequest)) {
        latestRequest = check.requestedAt;
      }
    }

    emit(
      state.copyWith(
        session: session,
        pauses: pauses,
        presenceCheck: pending,
        clearPresence: pending == null,
        clearCompleted: true,
      ),
    );

    _nextPresenceAt = (latestRequest ?? session.startedAt).add(
      presenceInterval,
    );

    _calculateTime();
  }

  // Timer

  void _startTimer() {
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (isClosed || !_foreground) return;

      _calculateTime();

      unawaited(_checkPresence());
    });
  }

  void _calculateTime() {
    final session = state.session;

    if (session == null || isClosed) return;

    final now = session.endedAt ?? DateTime.now().toUtc();

    final totalSeconds = now.difference(session.startedAt).inSeconds;

    final paused = state.pauses.fold<int>(
      0,
      (sum, pause) => sum + pause.durationSeconds(now),
    );

    final elapsed = totalSeconds - paused;

    emit(
      state.copyWith(
        elapsedSeconds: elapsed < 0 ? 0 : elapsed,
        pausedSeconds: paused < 0 ? 0 : paused,
      ),
    );
  }

  // Start Session

  Future<void> startSession(FocusStartRequest request) async {
    if (_blocked || !state.isReady || state.hasActiveSession) {
      return;
    }

    await _execute(() async {
      final session = await _repository.startSession(request);

      _presenceRetryAt = null;

      await _syncSession(session);
    });
  }

  // Pause

  Future<void> pauseSession() async {
    final session = state.session;

    if (_blocked || !state.isReady || session == null || !session.isRunning) {
      return;
    }

    await _execute(() async {
      final updated = await _repository.pauseSession(session.id);

      await _syncSession(updated);
    });
  }

  // Resume

  Future<void> resumeSession() async {
    final session = state.session;

    if (_blocked || !state.isReady || session == null || !session.isPaused) {
      return;
    }

    await _execute(() async {
      final updated = await _repository.resumeSession(session.id);

      await _syncSession(updated);
    });
  }

  // End Session

  Future<void> endSession({bool cancelled = false}) async {
    final session = state.session;

    if (_blocked || !state.isReady || session == null || !session.isActive) {
      return;
    }

    await _execute(() async {
      final completed = await _repository.endSession(
        session.id,
        cancelled: cancelled,
      );

      if (isClosed) return;

      _nextPresenceAt = null;
      _presenceRetryAt = null;

      final end = completed.endedAt ?? DateTime.now().toUtc();

      final initialPaused = state.pauses.fold<int>(
        0,
        (sum, pause) => sum + pause.durationSeconds(end),
      );

      final initialElapsed =
          end.difference(completed.startedAt).inSeconds - initialPaused;

      emit(
        state.copyWith(
          completedSession: completed,
          clearSession: true,
          clearPresence: true,

          elapsedSeconds: initialElapsed < 0 ? 0 : initialElapsed,

          pausedSeconds: initialPaused < 0 ? 0 : initialPaused,

          history: [
            completed,
            ...state.history.where((item) => item.id != completed.id),
          ],
        ),
      );

      // Reconcile final duration with saved pause records.

      final pauses = await _repository.getPauses(completed.id);

      if (isClosed) return;

      final paused = pauses.fold<int>(
        0,
        (sum, pause) => sum + pause.durationSeconds(end),
      );

      final elapsed = end.difference(completed.startedAt).inSeconds - paused;

      emit(
        state.copyWith(
          pauses: pauses,
          elapsedSeconds: elapsed < 0 ? 0 : elapsed,
          pausedSeconds: paused < 0 ? 0 : paused,
        ),
      );
    });
  }

  // Presence Check

  Future<void> _checkPresence() async {
    if (_blocked || !_foreground || !state.isReady) {
      return;
    }

    final session = state.session;

    if (session == null || !session.isRunning) {
      return;
    }

    final now = DateTime.now().toUtc();

    final retryAt = _presenceRetryAt;

    if (retryAt != null && now.isBefore(retryAt)) {
      return;
    }

    final pending = state.presenceCheck;

    if (pending != null) {
      if (pending.isExpired) {
        _presenceRetryAt = now.add(const Duration(seconds: 30));

        await respondToPresence(false);
      }

      return;
    }

    final next = _nextPresenceAt;

    if (next != null && !now.isBefore(next)) {
      await requestPresenceCheck();
    }
  }

  Future<void> requestPresenceCheck() async {
    final session = state.session;

    if (_blocked ||
        !state.isReady ||
        session == null ||
        !session.isRunning ||
        state.presenceCheck != null) {
      return;
    }

    await _execute(() async {
      try {
        final check = await _repository.createPresenceCheck(session.id);

        if (isClosed) return;

        emit(state.copyWith(presenceCheck: check));
      } finally {
        _nextPresenceAt = DateTime.now().toUtc().add(presenceInterval);
      }
    });
  }

  Future<void> respondToPresence(bool confirmed) async {
    final session = state.session;
    final presence = state.presenceCheck;

    if (_blocked || !state.isReady || session == null || presence == null) {
      return;
    }

    await _execute(() async {
      final response = await _repository.respondToPresence(
        sessionId: session.id,
        presenceId: presence.id,
        confirmed: confirmed,
      );

      if (isClosed) return;

      emit(
        state.copyWith(
          clearPresence: !response.isPending,

          presenceCheck: response.isPending ? response : null,
        ),
      );

      _presenceRetryAt = null;

      _nextPresenceAt = DateTime.now().toUtc().add(presenceInterval);
    });
  }

  // Manual Entry

  Future<bool> createManualSession(ManualSessionRequest request) async {
    if (_blocked || !state.isReady) return false;

    bool saved = false;

    await _execute(() async {
      await _repository.createManualSession(request);

      saved = true;

      final history = await _repository.getSessions();

      if (isClosed) return;

      emit(state.copyWith(history: history));
    }, reconcile: false);

    return saved;
  }

  // History

  Future<void> loadHistory() async {
    if (_blocked) return;

    await _execute(() async {
      final history = await _repository.getSessions();

      if (isClosed) return;

      emit(state.copyWith(history: history));
    }, reconcile: false);
  }

  Future<Duration> getSessionDuration(FocusSessionModel session) async {
    final pauses = await _repository.getPauses(session.id);

    final end = session.endedAt ?? DateTime.now().toUtc();

    final paused = pauses.fold<int>(
      0,
      (sum, pause) => sum + pause.durationSeconds(end),
    );

    final seconds = end.difference(session.startedAt).inSeconds - paused;

    return Duration(seconds: seconds < 0 ? 0 : seconds);
  }

  // Application Lifecycle

  void setForeground(bool value) {
    _foreground = value;

    if (value && !isClosed) {
      _calculateTime();
      unawaited(initialize());
    }
  }

  // Session Summary

  void dismissSummary() {
    if (isClosed) return;

    emit(
      state.copyWith(
        clearCompleted: true,
        elapsedSeconds: 0,
        pausedSeconds: 0,
        pauses: const [],
      ),
    );
  }

  // Safe Operations

  Future<void> _execute(
    Future<void> Function() action, {
    bool reconcile = true,
  }) async {
    if (_blocked) return;

    emit(state.copyWith(isBusy: true, clearError: true));

    try {
      await action();
    } catch (error) {
      if (isClosed) return;

      final message = _errorMessage(error);

      if (reconcile) {
        try {
          final session = await _repository.getActiveSession();

          await _syncSession(session);
        } catch (_) {
          if (!isClosed) {
            emit(state.copyWith(isReady: false));
          }
        }
      }

      if (isClosed) return;

      emit(state.copyWith(errorMessage: message));
    } finally {
      if (!isClosed) {
        emit(state.copyWith(isBusy: false));
      }
    }
  }

  String _errorMessage(Object error) {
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

      return 'Unable to connect to Bosla.';
    }

    return 'Unable to synchronize session data.';
  }

  @override
  Future<void> close() {
    _timer?.cancel();

    return super.close();
  }
}
