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
    this.dailySessionSeconds = const {},
    this.referenceDate,
    this.isLoading = true,
    this.error,
    this.period = 'today',
  });

  final List<FocusSessionModel> sessions;
  final List<ActivityModel> activities;
  final List<TaskModel> tasks;
  final List<GoalModel> goals;

  final Map<String, Map<DateTime, int>> dailySessionSeconds;

  final DateTime? referenceDate;

  final bool isLoading;
  final String? error;
  final String period;

  DateTime get today {
    final now = referenceDate ?? DateTime.now();

    return DateTime(now.year, now.month, now.day);
  }

  DateTime get periodStart => period == 'weekly'
      ? DateTime(today.year, today.month, today.day - 6)
      : today;

  DateTime get periodEnd => DateTime(today.year, today.month, today.day + 1);

  bool containsDate(DateTime date) {
    return !date.isBefore(periodStart) && date.isBefore(periodEnd);
  }

  List<DateTime> get weekDates {
    return List.generate(
      7,
      (index) => DateTime(today.year, today.month, today.day - 6 + index),
    );
  }

  int secondsForSession(String sessionId) {
    final entries = dailySessionSeconds[sessionId];

    if (entries == null) return 0;

    return entries.entries
        .where((entry) => containsDate(entry.key))
        .fold(0, (sum, entry) => sum + entry.value);
  }

  Map<String, int> get sessionSeconds {
    return {
      for (final session in sessions) session.id: secondsForSession(session.id),
    };
  }

  List<FocusSessionModel> get visibleSessions {
    return sessions.where((session) {
      return session.isCompleted && secondsForSession(session.id) > 0;
    }).toList();
  }

  int get trackedSeconds {
    return visibleSessions.fold(
      0,
      (sum, session) => sum + secondsForSession(session.id),
    );
  }

  int get averageDailySeconds {
    return trackedSeconds ~/ (period == 'weekly' ? 7 : 1);
  }

  int get completedTasks {
    return tasks.where((task) {
      final completedAt = task.completedAt;

      return task.isCompleted &&
          completedAt != null &&
          containsDate(completedAt.toLocal());
    }).length;
  }

  int get completedGoals {
    return goals.where((goal) {
      final completedAt = goal.completedAt;

      return goal.isCompleted &&
          completedAt != null &&
          containsDate(completedAt.toLocal());
    }).length;
  }

  Map<DateTime, int> get weeklyBreakdown {
    final result = {for (final date in weekDates) date: 0};

    for (final data in dailySessionSeconds.values) {
      for (final entry in data.entries) {
        if (result.containsKey(entry.key)) {
          result.update(entry.key, (value) => value + entry.value);
        }
      }
    }

    return result;
  }

  Map<String, int> get activityBreakdown {
    final result = <String, int>{};

    for (final session in visibleSessions) {
      final seconds = secondsForSession(session.id);

      result.update(
        session.activityId,
        (value) => value + seconds,
        ifAbsent: () => seconds,
      );
    }

    return result;
  }

  String activityName(String id) {
    for (final activity in activities) {
      if (activity.id == id) {
        return activity.name;
      }
    }

    return 'Activity';
  }

  String? get topActivityName {
    final entries = activityBreakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) return null;

    return activityName(entries.first.key);
  }

  AnalyticsState copyWith({String? period, bool? isLoading}) {
    return AnalyticsState(
      sessions: sessions,
      activities: activities,
      tasks: tasks,
      goals: goals,
      dailySessionSeconds: dailySessionSeconds,
      referenceDate: referenceDate,
      period: period ?? this.period,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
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
      final seenIds = <String>{};

      const limit = 100;

      var offset = 0;

      while (!isClosed) {
        final page = await _focus.getSessions(limit: limit, offset: offset);

        var added = 0;

        for (final session in page) {
          if (seenIds.add(session.id)) {
            sessions.add(session);
            added++;
          }
        }

        if (page.length < limit || added == 0) {
          break;
        }

        offset += page.length;
      }

      if (isClosed) return;

      final data = await (
        _activity.getActivities(),
        _task.getTasks(),
        _goal.getGoals(),
      ).wait;

      final now = DateTime.now();

      final today = DateTime(now.year, now.month, now.day);

      final weekStart = DateTime(now.year, now.month, now.day - 6);

      final weekEnd = DateTime(now.year, now.month, now.day + 1);

      final dailySeconds = <String, Map<DateTime, int>>{};

      for (final session in sessions) {
        if (isClosed) return;

        final endedAt = session.endedAt;

        if (!session.isCompleted ||
            endedAt == null ||
            !endedAt.isAfter(session.startedAt) ||
            !endedAt.isAfter(weekStart) ||
            !session.startedAt.isBefore(weekEnd)) {
          continue;
        }

        final pauses = await _focus.getPauses(session.id);

        final values = <DateTime, int>{};

        for (var index = 0; index < 7; index++) {
          final day = DateTime(
            weekStart.year,
            weekStart.month,
            weekStart.day + index,
          );

          final nextDay = DateTime(day.year, day.month, day.day + 1);

          final start = _later(session.startedAt, day);

          final end = _earlier(endedAt, _earlier(nextDay, now));

          if (!end.isAfter(start)) continue;

          values[day] = _activeSeconds(start: start, end: end, pauses: pauses);
        }

        dailySeconds[session.id] = values;
      }

      if (isClosed) return;

      emit(
        AnalyticsState(
          sessions: sessions,
          activities: data.$1,
          tasks: data.$2,
          goals: data.$3,
          dailySessionSeconds: dailySeconds,
          referenceDate: today,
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

  int _activeSeconds({
    required DateTime start,
    required DateTime end,
    required List<SessionPauseModel> pauses,
  }) {
    final sorted = [...pauses]
      ..sort((a, b) => a.pausedAt.compareTo(b.pausedAt));

    var pausedSeconds = 0;
    var previousEnd = start;

    for (final pause in sorted) {
      final pauseStart = _later(_later(pause.pausedAt, start), previousEnd);

      final pauseEnd = _earlier(pause.resumedAt ?? end, end);

      if (!pauseEnd.isAfter(pauseStart)) {
        continue;
      }

      pausedSeconds += pauseEnd.difference(pauseStart).inSeconds;

      previousEnd = pauseEnd;
    }

    final elapsed = end.difference(start).inSeconds;

    return (elapsed - pausedSeconds).clamp(0, elapsed).toInt();
  }

  DateTime _later(DateTime a, DateTime b) {
    return a.isAfter(b) ? a : b;
  }

  DateTime _earlier(DateTime a, DateTime b) {
    return a.isBefore(b) ? a : b;
  }

  void setPeriod(String period) {
    if (isClosed ||
        _loading ||
        state.period == period ||
        (period != 'today' && period != 'weekly')) {
      return;
    }

    emit(state.copyWith(period: period, isLoading: false));
  }
}
