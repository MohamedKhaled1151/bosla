import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/models/focus/focus_launch_arguments.dart';
import '../../../../core/data/models/task/task_model.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/feedback/app_dialog.dart';

import '../../../analytics/logic/analytics_cubit.dart';

import '../../../focus/logic/focus_cubit.dart';
import '../../../focus/logic/focus_state.dart';

import '../widgets/dashboard_compass.dart';
import '../widgets/current_focus_card.dart';
import '../widgets/upcoming_task_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onActivities,
    required this.onPlanner,
    required this.onTasks,
    required this.onFocus,
  });

  final VoidCallback onActivities;
  final VoidCallback onPlanner;
  final VoidCallback onTasks;
  final VoidCallback onFocus;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  final FocusCubit _focus = getIt<FocusCubit>();

  final AnalyticsCubit _analytics = getIt<AnalyticsCubit>();

  bool _opening = false;

  bool _visible = false;

  bool _foreground = true;

  bool _shown = false;

  bool _confirming = false;

  bool get _arabic {
    return Localizations.localeOf(context).languageCode == 'ar';
  }

  String _text(String english, String arabic) {
    return _arabic ? arabic : english;
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_confirming) return;

    final visible =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true);

    _syncVisibility(visible);
  }

  void _syncVisibility(bool shown) {
    _shown = shown;

    final visible = shown && _foreground;

    if (_visible == visible) return;

    _visible = visible;

    _focus.setForeground(visible);

    if (visible) {
      _analytics.load();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;

    _syncVisibility(_shown);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _focus.close();

    _analytics.close();

    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait<void>([_focus.initialize(), _analytics.load()]);
  }

  List<TaskModel> _todayTasks(List<TaskModel> tasks) {
    final today = DateTime.now();

    final result = tasks.where((task) {
      return !task.isCancelled &&
          DateUtils.isSameDay(task.scheduledDate, today);
    }).toList();

    result.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }

      return (a.scheduledTime ?? '99:99').compareTo(b.scheduledTime ?? '99:99');
    });

    return result;
  }

  Future<void> _startTask(TaskModel task) async {
    if (_opening ||
        task.isCompleted ||
        task.isCancelled ||
        _focus.state.hasActiveSession ||
        !_focus.state.isReady) {
      return;
    }

    _opening = true;

    try {
      await context.push(
        AppRoutes.startFocus,
        extra: FocusLaunchArguments(
          title: task.title,
          taskId: task.id,
          activityId: task.activityId,
          projectId: task.projectId,
          durationSeconds: task.estimatedDurationSeconds,
          quickTimer: true,
        ),
      );
    } finally {
      _opening = false;
    }
  }

  Future<void> _finishSession() async {
    if (_confirming || _focus.state.isBusy) return;

    final sessionId = _focus.state.session?.id;

    if (sessionId == null) return;

    _confirming = true;

    bool confirmed = false;

    try {
      confirmed = await AppDialog.confirm(
        context,
        title: _text('End session?', 'إنهاء الجلسة؟'),
        message: _text(
          'Your tracked time will be saved. The task will keep its current status.',
          'سيتم حفظ الوقت المسجل مع الاحتفاظ بحالة المهمة الحالية.',
        ),
        confirmText: context.l10n.save,
        cancelText: context.l10n.cancel,
      );
    } finally {
      _confirming = false;
    }

    if (!mounted ||
        !confirmed ||
        _focus.isClosed ||
        _focus.state.session?.id != sessionId) {
      return;
    }

    await _focus.endSession();

    if (!mounted || _focus.state.hasActiveSession) return;

    if (_focus.state.completedSession != null) {
      _focus.dismissSummary();

      await _analytics.load();
    }
  }

  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);

    final hours = duration.inHours;

    final minutes = duration.inMinutes.remainder(60);

    if (seconds < 60) {
      return _arabic ? '$seconds ث' : '${seconds}s';
    }

    return _arabic ? '$hours س $minutes د' : '${hours}h ${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    final typography = context.textTheme;

    return SafeArea(
      top: false,
      child: BlocBuilder<AnalyticsCubit, AnalyticsState>(
        bloc: _analytics,
        builder: (context, analytics) {
          final tasks = _todayTasks(analytics.tasks);

          final completedTasks = tasks.where((task) => task.isCompleted).length;

          return BlocBuilder<FocusCubit, FocusState>(
            bloc: _focus,
            builder: (context, focus) {
              final session = focus.session;

              final active = focus.hasActiveSession;

              final isFocus =
                  active &&
                  session?.isFocus == true &&
                  (session?.targetDurationSeconds ?? 0) > 0;

              final busy = focus.isBusy || focus.isLoading || !focus.isReady;

              final currentTask = analytics.tasks
                  .where((task) => task.id == session?.taskId)
                  .firstOrNull;

              final upcoming = tasks
                  .where((task) => task.id != session?.taskId)
                  .take(3)
                  .toList();

              final presence = focus.presenceCheck;

              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
                  children: [
                    Text(
                      MaterialLocalizations.of(
                        context,
                      ).formatFullDate(DateTime.now()),
                      style: typography.labelLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    AppSpacing.vertical4,

                    Text(
                      _text("Today's Focus", 'تركيز اليوم'),
                      style: typography.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    AppSpacing.vertical32,

                    if (focus.isLoading && !active)
                      const SizedBox(
                        height: 256,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else
                      DashboardCompass(
                        seconds: active
                            ? isFocus
                                  ? focus.remainingSeconds
                                  : focus.elapsedSeconds
                            : 0,

                        progress: isFocus ? focus.progress : 0,

                        isPaused: session?.isPaused ?? false,

                        isFocus: isFocus,

                        isActive: active,

                        onTap: widget.onFocus,
                      ),

                    AppSpacing.vertical32,

                    if (focus.errorMessage != null ||
                        analytics.error != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _text(
                                'Unable to refresh some data',
                                'تعذر تحديث بعض البيانات',
                              ),
                              style: typography.bodySmall?.copyWith(
                                color: colors.error,
                              ),
                            ),
                          ),

                          IconButton(
                            onPressed: _refresh,
                            icon: const Icon(Icons.refresh),
                          ),
                        ],
                      ),

                      AppSpacing.vertical16,
                    ],

                    if (presence != null &&
                        presence.isPending &&
                        !presence.isExpired) ...[
                      Card(
                        child: Padding(
                          padding: AppSpacing.cardPadding,
                          child: Column(
                            children: [
                              Text(
                                _text('Still focused?', 'لسه مركز؟'),
                                style: typography.titleMedium,
                              ),

                              AppSpacing.vertical12,

                              Wrap(
                                spacing: 12,
                                children: [
                                  FilledButton(
                                    onPressed: busy
                                        ? null
                                        : () {
                                            _focus.respondToPresence(true);
                                          },
                                    child: Text(_text('Yes', 'أيوه')),
                                  ),

                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : () {
                                            _focus.respondToPresence(false);
                                          },
                                    child: Text(
                                      _text('I got distracted', 'اتشتت'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      AppSpacing.vertical16,
                    ],

                    if (active && session != null) ...[
                      CurrentFocusCard(
                        title:
                            currentTask?.title ??
                            focus.activityName(session.activityId),

                        startedAt: session.startedAt,

                        elapsedSeconds: focus.elapsedSeconds,

                        remainingSeconds: focus.remainingSeconds,

                        progress: focus.progress,

                        isPaused: session.isPaused,

                        isFocus: isFocus,

                        isBusy: busy,

                        onPauseResume: () {
                          if (session.isPaused) {
                            _focus.resumeSession();
                          } else {
                            _focus.pauseSession();
                          }
                        },

                        onComplete: _finishSession,
                      ),

                      AppSpacing.vertical24,
                    ],

                    if (!analytics.isLoading && analytics.error == null) ...[
                      _buildStatistics(
                        completedTasks: completedTasks,
                        totalTasks: tasks.length,
                        trackedSeconds: analytics.trackedSeconds,
                        sessions: analytics.visibleSessions.length,
                      ),

                      AppSpacing.vertical24,
                    ],

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _text('UPCOMING', 'المهام القادمة'),
                            style: typography.labelLarge?.copyWith(
                              color: colors.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                              letterSpacing: _arabic ? 0 : 1,
                            ),
                          ),
                        ),

                        TextButton(
                          onPressed: widget.onPlanner,
                          child: Text(_text('View Calendar', 'عرض التقويم')),
                        ),
                      ],
                    ),

                    AppSpacing.vertical8,

                    if (analytics.isLoading) const LinearProgressIndicator(),

                    if (upcoming.isEmpty &&
                        analytics.error == null &&
                        !analytics.isLoading)
                      _buildEmptyState(),

                    ...upcoming.map(
                      (task) => UpcomingTaskCard(
                        task: task,
                        enabled: !busy && !active,
                        onStart: () => _startTask(task),
                      ),
                    ),

                    if (upcoming.isNotEmpty)
                      Center(
                        child: TextButton(
                          onPressed: widget.onTasks,
                          child: Text(
                            _text('View all tasks', 'عرض جميع المهام'),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatistics({
    required int completedTasks,
    required int totalTasks,
    required int trackedSeconds,
    required int sessions,
  }) {
    return Row(
      children: [
        Expanded(
          child: _metric(
            '$completedTasks/$totalTasks',
            _text('Tasks', 'المهام'),
          ),
        ),

        _divider(),

        Expanded(
          child: _metric(
            _formatDuration(trackedSeconds),
            _text('Logged time', 'الوقت المسجل'),
          ),
        ),

        _divider(),

        Expanded(child: _metric('$sessions', _text('Sessions', 'الجلسات'))),
      ],
    );
  }

  Widget _metric(String value, String label) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: context.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),

        AppSpacing.vertical4,

        Text(
          label,
          textAlign: TextAlign.center,
          style: context.textTheme.bodySmall?.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _divider() {
    return Container(width: 1, height: 32, color: context.colorScheme.outline);
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(
            Icons.event_available_outlined,
            color: context.colorScheme.onSurfaceVariant,
            size: 36,
          ),

          AppSpacing.vertical12,

          Text(
            _text(
              'No other tasks scheduled today',
              'لا توجد مهام أخرى مجدولة اليوم',
            ),
            textAlign: TextAlign.center,
            style: context.textTheme.bodyMedium,
          ),

          AppSpacing.vertical8,

          TextButton.icon(
            onPressed: widget.onTasks,
            icon: const Icon(Icons.add_rounded),
            label: Text(_text('Choose a task', 'اختيار مهمة')),
          ),
        ],
      ),
    );
  }
}
