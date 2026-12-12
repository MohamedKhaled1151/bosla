import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/focus/focus_session_model.dart';
import '../../../core/data/models/activity/activity_model.dart';
import '../../../core/data/models/task/task_model.dart';
import '../../../core/data/models/goal/goal_model.dart';

import '../../../core/data/repositories/focus/focus_repository.dart';
import '../../../core/data/repositories/activity/activity_repository.dart';
import '../../../core/data/repositories/task/task_repository.dart';
import '../../../core/data/repositories/goal/goal_repository.dart';

class AnalyticsState {
  const AnalyticsState({
    this.sessions = const [],
    this.activities = const [],
    this.tasks = const [],
    this.goals = const [],
    this.sessionSeconds = const {},
    this.isLoading = true,
    this.error,
    this.period = 'today',
  });

  final List<FocusSessionModel> sessions;
  final List<ActivityModel> activities;
  final List<TaskModel> tasks;
  final List<GoalModel> goals;

  final Map<String, int> sessionSeconds;

  final bool isLoading;

  final String? error;

  final String period;

  List<FocusSessionModel> get visibleSessions {
    final now = DateTime.now();

    final today = DateTime(now.year, now.month, now.day);

    final start = period == 'weekly'
        ? DateTime(today.year, today.month, today.day - 6)
        : today;

    final end = DateTime(today.year, today.month, today.day + 1);

    return sessions.where((session) {
      final date = session.startedAt.toLocal();

      return session.isCompleted && !date.isBefore(start) && date.isBefore(end);
    }).toList();
  }

  int get trackedSeconds {
    return visibleSessions.fold(
      0,
      (sum, session) => sum + (sessionSeconds[session.id] ?? 0),
    );
  }

  int get completedTasks => tasks.where((task) => task.isCompleted).length;

  int get completedGoals => goals.where((goal) => goal.isCompleted).length;

  Map<String, int> get activityBreakdown {
    final result = <String, int>{};

    for (final session in visibleSessions) {
      result.update(
        session.activityId,
        (value) => value + (sessionSeconds[session.id] ?? 0),
        ifAbsent: () => sessionSeconds[session.id] ?? 0,
      );
    }

    return result;
  }

  String activityName(String id) {
    for (final activity in activities) {
      if (activity.id == id) return activity.name;
    }

    return 'Activity';
  }
}

class AnalyticsCubit extends Cubit<AnalyticsState> {
  AnalyticsCubit(this._focus, this._activity, this._task, this._goal)
    : super(const AnalyticsState());

  final FocusRepository _focus;
  final ActivityRepository _activity;
  final TaskRepository _task;
  final GoalRepository _goal;

  bool _loading = false;

  Future<void> load() async {
    if (_loading || isClosed) return;

    _loading = true;

    emit(AnalyticsState(period: state.period, isLoading: true));

    try {
      final sessions = <FocusSessionModel>[];

      const limit = 100;
      var offset = 0;

      while (true) {
        final page = await _focus.getSessions(limit: limit, offset: offset);

        sessions.addAll(page);

        if (page.length < limit) break;

        offset += page.length;
      }

      final data = await (
        _activity.getActivities(),
        _task.getTasks(),
        _goal.getGoals(),
      ).wait;

      final seconds = <String, int>{};

      final now = DateTime.now();

      final start = DateTime(now.year, now.month, now.day - 6);

      for (final session in sessions) {
        if (isClosed) return;

        if (!session.isCompleted ||
            session.endedAt == null ||
            session.startedAt.toLocal().isBefore(start)) {
          continue;
        }

        final pauses = await _focus.getPauses(session.id);

        final endedAt = session.endedAt!;

        final elapsed = endedAt.difference(session.startedAt).inSeconds;

        final paused = pauses.fold<int>(
          0,
          (sum, pause) => sum + pause.durationSeconds(endedAt),
        );

        final duration = elapsed - paused;

        seconds[session.id] = duration < 0 ? 0 : duration;
      }

      if (isClosed) return;

      emit(
        AnalyticsState(
          sessions: sessions,
          activities: data.$1,
          tasks: data.$2,
          goals: data.$3,
          sessionSeconds: seconds,
          period: state.period,
          isLoading: false,
        ),
      );
    } catch (_) {
      if (isClosed) return;

      emit(
        AnalyticsState(
          isLoading: false,
          period: state.period,
          error: 'Unable to load analytics.',
        ),
      );
    } finally {
      _loading = false;
    }
  }

  void setPeriod(String period) {
    if (isClosed || _loading) return;

    emit(
      AnalyticsState(
        sessions: state.sessions,
        activities: state.activities,
        tasks: state.tasks,
        goals: state.goals,
        sessionSeconds: state.sessionSeconds,
        isLoading: false,
        error: state.error,
        period: period,
      ),
    );
  }
}
