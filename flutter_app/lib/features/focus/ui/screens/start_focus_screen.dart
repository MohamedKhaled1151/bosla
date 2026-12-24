import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';

import '../../../../core/data/models/focus/focus_launch_arguments.dart';
import '../../../../core/data/models/focus/focus_start_request.dart';

import '../../../../core/data/repositories/task/task_repository.dart';
import '../../../../core/data/repositories/studio/studio_repository.dart';

import '../../../../core/routing/app_routes.dart';

import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';

import '../../logic/focus_cubit.dart';
import '../../logic/focus_state.dart';

import '../widgets/focus_task_picker.dart';

import 'active_focus_screen.dart';
import 'focus_complete_screen.dart';
import 'manual_time_entry_screen.dart';
import 'session_history_screen.dart';

class StartFocusScreen extends StatefulWidget {
  const StartFocusScreen({
    super.key,
    this.arguments,
  });

  final FocusLaunchArguments? arguments;

  @override
  State<StartFocusScreen> createState() =>
      _StartFocusScreenState();
}

class _StartFocusScreenState extends State<StartFocusScreen>
    with WidgetsBindingObserver {
  late final FocusCubit _cubit;

  FocusLaunchArguments? _link;

  String? _activityId;
  String? _error;

  bool _quickStart = false;
  bool _stopwatch = true;
  bool _starting = false;

  int _minutes = 25;

  bool get _ar =>
      Localizations.localeOf(context).languageCode == 'ar';

  String _text(String arabic, String english) {
    return _ar ? arabic : english;
  }

  @override
  void initState() {
    super.initState();

    _cubit = context.read<FocusCubit>();

    _link = widget.arguments;

    _activityId = _link?.activityId;

    _quickStart = _link?.quickTimer == true;

    _stopwatch = _quickStart ||
        _link == null ||
        (_link?.durationSeconds ?? 0) <= 0;

    final seconds = _link?.durationSeconds ?? 0;

    if (seconds > 0) {
      _minutes = (seconds / 60)
          .ceil()
          .clamp(1, 1440)
          .toInt();
    }

    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _tryQuickStart(_cubit.state);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_cubit.isClosed) {
      _cubit.setForeground(
        state == AppLifecycleState.resumed,
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  void _tryQuickStart(FocusState state) {
    if (!_quickStart) return;

    if (state.hasActiveSession ||
        state.completedSession != null ||
        state.errorMessage != null) {
      _quickStart = false;
      return;
    }

    if (!state.isReady || state.isBusy || state.isLoading) {
      return;
    }

    _quickStart = false;

    final validActivity = state.activities.any(
          (item) =>
      item.id == _activityId && !item.isArchived,
    );

    if (_link?.projectId == null && !validActivity) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.isCurrentOf(context) == true) {
        _start();
      }
    });

    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _start() async {
    final state = _cubit.state;

    if (_starting ||
        !state.isReady ||
        state.hasActiveSession ||
        state.isBusy ||
        state.isLoading) {
      return;
    }

    setState(() {
      _starting = true;
      _error = null;
    });

    try {
      var activityId = _activityId;

      var projectId = _link?.projectId;

      final taskId = _link?.taskId;

      if (taskId != null) {
        final task =
        await getIt<TaskRepository>().getTask(taskId);

        if (!mounted) return;

        if (task.isCompleted || task.isCancelled) {
          _error = _text(
            'المهمة مكتملة أو ملغاة',
            'This task is completed or cancelled',
          );

          return;
        }

        if (projectId != null &&
            projectId != task.projectId) {
          _error = _text(
            'تغيّر ارتباط المشروع، افتح المهمة مرة أخرى',
            'Project changed. Reopen the task.',
          );

          return;
        }

        projectId = task.projectId;

        if (task.activityId != null) {
          activityId = task.activityId;
        } else if (_link?.activityId != null &&
            projectId == null &&
            _link?.planItemId == null) {
          _error = _text(
            'تغيّر نشاط المهمة، افتحها مرة أخرى',
            'Task activity changed. Reopen the task.',
          );

          return;
        }
      }

      if (projectId != null) {
        final project = await getIt<StudioRepository>()
            .getProject(projectId);

        if (!mounted) return;

        if (project.isArchived) {
          _error = _text(
            'المشروع مؤرشف',
            'This project is archived',
          );

          return;
        }

        if (activityId != null &&
            activityId != project.activityId) {
          _error = _text(
            'نشاط المهمة مختلف عن نشاط المشروع',
            'Task and project activities do not match',
          );

          return;
        }

        activityId = project.activityId;
      }

      final available = _cubit.state.activities.any(
            (item) =>
        item.id == activityId && !item.isArchived,
      );

      if (activityId == null || !available) {
        _error = _text(
          'اختار نشاطًا متاحًا للبدء',
          'Choose an available activity',
        );

        return;
      }

      if (!mounted ||
          _cubit.isClosed ||
          _cubit.state.hasActiveSession ||
          ModalRoute.isCurrentOf(context) != true) {
        return;
      }

      await _cubit.startSession(
        FocusStartRequest(
          activityId: activityId,

          taskId: taskId,

          projectId: projectId,

          planItemId: _link?.planItemId,

          sessionType: _stopwatch ? 'stopwatch' : 'focus',

          targetDurationSeconds:
          _stopwatch ? null : _minutes * 60,
        ),
      );
    } catch (_) {
      if (mounted) {
        _error = _text(
          'تعذر التحقق من بيانات الجلسة، حاول مرة أخرى',
          'Unable to verify session details. Try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _starting = false;
        });
      }
    }
  }

  Future<void> _chooseTask() async {
    final result = await FocusTaskPicker.show(context);

    if (!mounted || result == null) return;

    setState(() {
      _activityId = result.activityId;

      _error = null;
      _quickStart = false;

      _link = FocusLaunchArguments(
        title: result.title,

        taskId: result.id,

        activityId: result.activityId,

        projectId: result.projectId,

        durationSeconds: result.estimatedDurationSeconds,
      );

      final seconds = result.estimatedDurationSeconds ?? 0;

      _minutes = seconds > 0
          ? (seconds / 60).ceil().clamp(1, 1440).toInt()
          : 25;
    });
  }

  void _clearTask() {
    setState(() {
      _link = null;
      _activityId = null;
      _quickStart = false;
      _error = null;
    });
  }

  Future<void> _customDuration() async {
    var input = '';

    final result = await showDialog<int>(
      context: context,

      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, update) {
            final normalized = input.split('').map((char) {
              final index = '٠١٢٣٤٥٦٧٨٩'.indexOf(char);

              return index < 0 ? char : index.toString();
            }).join();

            final minutes = int.tryParse(normalized);

            return AlertDialog(
              title: Text(
                _text('المدة بالدقائق', 'Duration in minutes'),
              ),

              content: TextField(
                autofocus: true,

                keyboardType: TextInputType.number,

                decoration: const InputDecoration(
                  hintText: '1 – 1440',
                ),

                onChanged: (value) {
                  update(() {
                    input = value.trim();
                  });
                },
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },

                  child: Text(
                    _text('إلغاء', 'Cancel'),
                  ),
                ),

                FilledButton(
                  onPressed: minutes == null ||
                      minutes < 1 ||
                      minutes > 1440
                      ? null
                      : () {
                    Navigator.pop(
                      dialogContext,
                      minutes,
                    );
                  },

                  child: Text(
                    _text('تأكيد', 'Done'),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (mounted && result != null) {
      setState(() {
        _minutes = result;
      });
    }
  }

  Future<void> _open(Widget child) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: _cubit,
          child: child,
        ),
      ),
    );

    if (mounted && !_cubit.isClosed) {
      await _cubit.initialize();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    return BlocConsumer<FocusCubit, FocusState>(
      listener: (_, state) {
        _tryQuickStart(state);
      },

      builder: (context, state) {
        if (state.hasActiveSession) {
          final sameTask = _link?.taskId != null &&
              state.session?.taskId == _link?.taskId;

          return ActiveFocusScreen(
            title: sameTask ? _link?.title : null,
          );
        }

        if (state.completedSession != null) {
          return const FocusCompleteScreen();
        }

        final busy =
            state.isBusy || state.isLoading || _starting;

        final activities = {
          for (final activity in state.activities)
            if (!activity.isArchived)
              activity.id: activity.name,
        };

        final selected = activities.containsKey(_activityId)
            ? _activityId
            : null;

        final linkedActivity =
            _link?.activityId != null && selected != null;

        final projectLinked = _link?.projectId != null;

        final durations = {
          15,
          25,
          45,
          60,
          _minutes,
        }.toList()
          ..sort();

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _text('التركيز', 'Focus'),
            ),

            actions: [
              IconButton(
                tooltip: _text('سجل الجلسات', 'History'),

                onPressed: busy
                    ? null
                    : () => _open(
                  const SessionHistoryScreen(),
                ),

                icon: const Icon(Icons.history_rounded),
              ),
            ],
          ),

          body: SafeArea(
            child: ListView(
              padding: AppSpacing.screenPadding,

              children: [
                if (busy) ...[
                  const LinearProgressIndicator(),

                  AppSpacing.vertical16,
                ],

                if (_error != null ||
                    state.errorMessage != null) ...[
                  Text(
                    _error ?? state.errorMessage!,

                    style: TextStyle(
                      color: colors.error,
                    ),
                  ),

                  TextButton.icon(
                    onPressed: busy ? null : _cubit.initialize,

                    icon: const Icon(Icons.refresh_rounded),

                    label: Text(
                      _text('إعادة المحاولة', 'Retry'),
                    ),
                  ),
                ],

                Text(
                  _text(
                    'هتركز على إيه؟',
                    'What will you focus on?',
                  ),

                  style: context.textTheme.headlineSmall,
                ),

                AppSpacing.vertical16,

                AppCard(
                  padding: EdgeInsets.zero,

                  child: ListTile(
                    onTap: busy ? null : _chooseTask,

                    leading: Icon(
                      Icons.task_alt_rounded,
                      color: colors.primary,
                    ),

                    title: Text(
                      _link?.title ??
                          _text(
                            'اختار مهمة',
                            'Choose a task',
                          ),

                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    subtitle: Text(
                      _link == null
                          ? _text('اختياري', 'Optional')
                          : _text(
                        'اضغط لتغيير المهمة',
                        'Tap to change task',
                      ),
                    ),

                    trailing: _link == null
                        ? const Icon(
                      Icons.chevron_right_rounded,
                    )
                        : IconButton(
                      onPressed:
                      busy ? null : _clearTask,

                      icon: const Icon(
                        Icons.close_rounded,
                      ),
                    ),
                  ),
                ),

                AppSpacing.vertical16,

                if (projectLinked)
                  AppCard(
                    child: Row(
                      children: [
                        Icon(
                          Icons.work_outline_rounded,
                          color: colors.primary,
                        ),

                        AppSpacing.horizontal12,

                        Expanded(
                          child: Text(
                            _text(
                              'سيتم تسجيل الوقت داخل المشروع المرتبط',
                              'Time will be tracked against the linked project',
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    key: ValueKey((selected, _link?.taskId)),

                    initialValue: selected,

                    isExpanded: true,

                    decoration: InputDecoration(
                      labelText: _text('النشاط', 'Activity'),

                      prefixIcon: const Icon(
                        Icons.category_outlined,
                      ),
                    ),

                    items: [
                      for (final item in activities.entries)
                        DropdownMenuItem<String>(
                          value: item.key,

                          child: Text(
                            item.value,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],

                    onChanged: busy || linkedActivity
                        ? null
                        : (value) {
                      setState(() {
                        _activityId = value;
                        _error = null;
                      });
                    },
                  ),

                if (activities.isEmpty && !busy)
                  TextButton.icon(
                    onPressed: () async {
                      await context.push(
                        AppRoutes.activities,
                      );

                      if (mounted && !_cubit.isClosed) {
                        await _cubit.initialize();
                      }
                    },

                    icon: const Icon(Icons.add),

                    label: Text(
                      _text(
                        'إضافة نشاط',
                        'Create activity',
                      ),
                    ),
                  ),

                AppSpacing.vertical24,

                SegmentedButton<bool>(
                  showSelectedIcon: false,

                  segments: [
                    ButtonSegment(
                      value: true,

                      icon: const Icon(Icons.timer_outlined),

                      label: Text(
                        _text('ساعة إيقاف', 'Stopwatch'),
                      ),
                    ),

                    ButtonSegment(
                      value: false,

                      icon: const Icon(
                        Icons.center_focus_strong_rounded,
                      ),

                      label: Text(
                        _text('تركيز', 'Focus'),
                      ),
                    ),
                  ],

                  selected: {_stopwatch},

                  onSelectionChanged: busy
                      ? null
                      : (value) {
                    setState(() {
                      _stopwatch = value.first;
                    });
                  },
                ),

                AppSpacing.vertical32,

                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),

                  child: Text(
                    _stopwatch
                        ? '00:00:00'
                        : '${(_minutes ~/ 60).toString().padLeft(2, '0')}:'
                        '${(_minutes % 60).toString().padLeft(2, '0')}:00',

                    key: ValueKey((_stopwatch, _minutes)),

                    textAlign: TextAlign.center,

                    textDirection: TextDirection.ltr,

                    style: context.textTheme.displayMedium
                        ?.copyWith(
                      fontWeight: FontWeight.w700,

                      fontFeatures: const [
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),

                AppSpacing.vertical12,

                Text(
                  _stopwatch
                      ? _text(
                    'اشتغل براحتك وسجّل وقتك الفعلي',
                    'Track your actual working time',
                  )
                      : _text(
                    'حدد مدة جلسة التركيز',
                    'Choose your focus duration',
                  ),

                  textAlign: TextAlign.center,

                  style: context.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),

                if (!_stopwatch) ...[
                  AppSpacing.vertical24,

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,

                    alignment: WrapAlignment.center,

                    children: [
                      for (final duration in durations)
                        ChoiceChip(
                          selected: _minutes == duration,

                          label: Text(
                            '$duration ${_ar ? "د" : "min"}',
                          ),

                          onSelected: busy
                              ? null
                              : (_) {
                            setState(() {
                              _minutes = duration;
                            });
                          },
                        ),

                      ActionChip(
                        label: Text(
                          _text('مخصص', 'Custom'),
                        ),

                        onPressed:
                        busy ? null : _customDuration,
                      ),
                    ],
                  ),
                ],

                AppSpacing.vertical32,

                FilledButton.icon(
                  onPressed: busy ||
                      !state.isReady ||
                      (selected == null && !projectLinked)
                      ? null
                      : _start,

                  icon: const Icon(
                    Icons.play_arrow_rounded,
                    size: 28,
                  ),

                  label: Text(
                    _stopwatch
                        ? _text('ابدأ المؤقت', 'Start timer')
                        : _text('ابدأ التركيز', 'Start focus'),
                  ),
                ),

                AppSpacing.vertical12,

                TextButton.icon(
                  onPressed: busy || !state.isReady
                      ? null
                      : () => _open(
                    const ManualTimeEntryScreen(),
                  ),

                  icon: const Icon(
                    Icons.edit_calendar_outlined,
                  ),

                  label: Text(
                    _text(
                      'تسجيل وقت يدوي',
                      'Log time manually',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}