import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/models/planner/plan_model.dart';
import '../../../core/data/models/planner/plan_item_model.dart';
import '../../../core/data/models/settings/settings_model.dart';

import '../../../core/data/repositories/planner/planner_repository.dart';
import '../../../core/data/repositories/settings/settings_repository.dart';

import 'analytics_cubit.dart';

class PlanningMetricsState {
  const PlanningMetricsState({
    this.plans = const [],
    this.items = const [],
    this.settings,
    this.selectedPlanId,
    this.isLoading = true,
    this.planningError = false,
    this.capacityError = false,
  });

  final List<PlanModel> plans;
  final List<PlanItemModel> items;
  final SettingsModel? settings;

  final String? selectedPlanId;

  final bool isLoading;
  final bool planningError;
  final bool capacityError;

  int get dailyCapacitySeconds => (settings?.dailyProductiveMinutes ?? 0) * 60;

  DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  DateTime _planEnd(PlanModel plan) {
    return DateTime(
      plan.endDate.year,
      plan.endDate.month,
      plan.endDate.day + 1,
    );
  }

  List<PlanModel> availablePlans(AnalyticsState analytics) {
    final result = plans.where((plan) {
      return (plan.isActive || plan.isCompleted) &&
          _dateOnly(plan.startDate).isBefore(analytics.periodEnd) &&
          _planEnd(plan).isAfter(analytics.periodStart);
    }).toList();

    result.sort((a, b) {
      if (a.isActive != b.isActive) {
        return a.isActive ? -1 : 1;
      }

      return b.startDate.compareTo(a.startDate);
    });

    return result;
  }

  PlanTimeResult compare(PlanModel plan, AnalyticsState analytics) {
    final planStart = _dateOnly(plan.startDate);
    final planEnd = _planEnd(plan);

    final start = planStart.isAfter(analytics.periodStart)
        ? planStart
        : analytics.periodStart;

    final end = planEnd.isBefore(analytics.periodEnd)
        ? planEnd
        : analytics.periodEnd;

    if (!end.isAfter(start)) {
      return const PlanTimeResult(plannedSeconds: 0, actualSeconds: 0);
    }

    final intervals = <({DateTime start, DateTime end})>[];

    for (final item in items) {
      if (item.planId != plan.id || item.isBreak || item.isCancelled) {
        continue;
      }

      final itemStart = item.scheduledStart.toLocal();

      final itemEnd = item.scheduledEnd.toLocal();

      final clippedStart = itemStart.isAfter(start) ? itemStart : start;

      final clippedEnd = itemEnd.isBefore(end) ? itemEnd : end;

      if (clippedEnd.isAfter(clippedStart)) {
        intervals.add((start: clippedStart, end: clippedEnd));
      }
    }

    intervals.sort((a, b) => a.start.compareTo(b.start));

    var plannedSeconds = 0;
    var countedUntil = start;

    for (final interval in intervals) {
      final effectiveStart = interval.start.isAfter(countedUntil)
          ? interval.start
          : countedUntil;

      if (interval.end.isAfter(effectiveStart)) {
        plannedSeconds += interval.end.difference(effectiveStart).inSeconds;

        countedUntil = interval.end;
      }
    }

    final actualSeconds = analytics.weeklyBreakdown.entries
        .where((entry) => !entry.key.isBefore(start) && entry.key.isBefore(end))
        .fold<int>(0, (sum, entry) => sum + entry.value);

    return PlanTimeResult(
      plannedSeconds: plannedSeconds,
      actualSeconds: actualSeconds,
    );
  }
}

class PlanTimeResult {
  const PlanTimeResult({
    required this.plannedSeconds,
    required this.actualSeconds,
  });

  final int plannedSeconds;
  final int actualSeconds;

  int get difference => actualSeconds - plannedSeconds;

  double get progress {
    if (plannedSeconds == 0) return 0;

    return actualSeconds / plannedSeconds;
  }
}

class PlanningMetricsCubit extends Cubit<PlanningMetricsState> {
  PlanningMetricsCubit(this._planner, this._settings)
    : super(const PlanningMetricsState());

  final PlannerRepository _planner;
  final SettingsRepository _settings;

  bool _loading = false;

  Future<(List<PlanModel>, List<PlanItemModel>)?> _loadPlans() async {
    try {
      return await (_planner.getPlans(), _planner.getPlanItems()).wait;
    } catch (_) {
      return null;
    }
  }

  Future<SettingsModel?> _loadSettings() async {
    try {
      return await _settings.getSettings();
    } catch (_) {
      return null;
    }
  }

  Future<void> load() async {
    if (_loading || isClosed) return;

    _loading = true;

    emit(PlanningMetricsState(selectedPlanId: state.selectedPlanId));

    try {
      final result = await (_loadPlans(), _loadSettings()).wait;

      if (isClosed) return;

      emit(
        PlanningMetricsState(
          plans: result.$1?.$1 ?? const [],
          items: result.$1?.$2 ?? const [],
          settings: result.$2,
          selectedPlanId: state.selectedPlanId,
          isLoading: false,
          planningError: result.$1 == null,
          capacityError: result.$2 == null,
        ),
      );
    } finally {
      _loading = false;
    }
  }

  void selectPlan(String id) {
    if (isClosed || state.isLoading) return;

    emit(
      PlanningMetricsState(
        plans: state.plans,
        items: state.items,
        settings: state.settings,
        selectedPlanId: id,
        isLoading: false,
        planningError: state.planningError,
        capacityError: state.capacityError,
      ),
    );
  }
}
