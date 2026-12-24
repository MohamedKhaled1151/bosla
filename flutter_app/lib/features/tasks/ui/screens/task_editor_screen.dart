import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';

import '../../../../core/data/models/task/task_model.dart';
import '../../../../core/data/models/task/task_request.dart';

import '../../../../core/data/models/goal/goal_model.dart';

import '../../../../core/data/models/studio/studio_project_model.dart';

import '../../../../core/data/repositories/studio/studio_repository.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../goals/ui/screens/goal_editor_screen.dart';

import '../../logic/tasks_cubit.dart';
import '../../logic/tasks_state.dart';

class TaskEditorScreen extends StatefulWidget {
  const TaskEditorScreen({
    super.key,
    this.task,
    this.initialGoalId,
    this.initialProject,
    this.initialProjectId,
    this.initialDate,
  });

  final TaskModel? task;
  final String? initialGoalId;
  final String? initialProjectId;
  final StudioProjectModel? initialProject;
  final DateTime? initialDate;

  @override
  State<TaskEditorScreen> createState() =>
      _TaskEditorScreenState();
}

class _TaskEditorScreenState extends State<TaskEditorScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _minutes = TextEditingController();
  final _step = TextEditingController();

  final _steps = <Map<String, dynamic>>[];

  final _projects = <String, StudioProjectModel>{};

  String? _goalId;
  String? _activityId;
  String? _projectId;

  String? _scheduledTime;

  String _priority = 'medium';

  DateTime? _scheduledDate;
  DateTime? _dueAt;

  bool _loadingProjects = false;
  bool _projectsFailed = false;

  bool get _editing => widget.task != null;

  bool get _ar =>
      Localizations.localeOf(context).languageCode == 'ar';

  String _text(String arabic, String english) {
    return _ar ? arabic : english;
  }

  @override
  void initState() {
    super.initState();

    final original = widget.task;

    final task = original == null
        ? null
        : context
        .read<TasksCubit>()
        .state
        .tasks
        .where((item) => item.id == original.id)
        .firstOrNull ??
        original;

    _title.text = task?.title ?? '';

    _description.text = task?.description ?? '';

    if (task?.estimatedDurationSeconds != null) {
      _minutes.text =
          ((task!.estimatedDurationSeconds! + 59) ~/ 60)
              .toString();
    }

    _goalId = task?.goalId ?? widget.initialGoalId;

    _projectId = task?.projectId ??
        widget.initialProject?.id ??
        widget.initialProjectId;

    _activityId =
        task?.activityId ?? widget.initialProject?.activityId;

    _priority = task?.priority ?? 'medium';

    _scheduledDate = task == null
        ? widget.initialDate ?? DateTime.now()
        : task.scheduledDate;

    _scheduledTime = task?.scheduledTime;

    _dueAt = task?.dueAt?.toLocal();

    if (task != null) {
      _steps.addAll(
        task.checklist.map(
              (item) => Map<String, dynamic>.from(item),
        ),
      );
    }

    final project = widget.initialProject;

    if (project != null) {
      _projects[project.id] = project;
    }

    _loadProjects();
  }

  Future<void> _loadProjects() async {
    if (_loadingProjects) return;

    setState(() {
      _loadingProjects = true;
      _projectsFailed = false;
    });

    try {
      final projects =
      await getIt<StudioRepository>().getProjects();

      if (!mounted) return;

      for (final project in projects) {
        _projects[project.id] = project;
      }

      final selected = _projects[_projectId];

      if (selected != null) {
        _activityId = selected.activityId;
      }
    } catch (_) {
      if (mounted) {
        _projectsFailed = true;
      }
    } finally {
      if (mounted) {
        setState(() {
          _loadingProjects = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _minutes.dispose();
    _step.dispose();

    super.dispose();
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  bool _addStep() {
    final value = _step.text.trim();

    if (value.isEmpty) return true;

    if (_steps.length >= 100 || value.length > 200) {
      _message(
        _text(
          'الحد الأقصى 100 خطوة و200 حرف لكل خطوة',
          'Maximum 100 steps and 200 characters per step',
        ),
      );

      return false;
    }

    setState(() {
      _steps.add({
        'title': value,
        'done': false,
      });

      _step.clear();
    });

    return true;
  }

  Future<void> _save() async {
    final cubit = context.read<TasksCubit>();

    if (cubit.state.isSaving ||
        cubit.state.isLoading ||
        !cubit.state.isReady) {
      return;
    }

    final title = _title.text.trim();

    if (title.isEmpty || title.length > 200) {
      _message(
        _text(
          'اكتب اسم المهمة بحد أقصى 200 حرف',
          'Enter a task title up to 200 characters',
        ),
      );

      return;
    }

    final rawMinutes = _minutes.text.trim().split('').map((c) {
      final index = '٠١٢٣٤٥٦٧٨٩'.indexOf(c);

      return index < 0 ? c : index.toString();
    }).join();

    final minutes = int.tryParse(rawMinutes);

    if (rawMinutes.isNotEmpty &&
        (minutes == null || minutes <= 0)) {
      _message(
        _text(
          'اكتب مدة صحيحة بالدقائق',
          'Enter a positive duration in minutes',
        ),
      );

      return;
    }

    if (_projectId != null) {
      final project = _projects[_projectId];

      if (_loadingProjects ||
          (project == null &&
              _projectId != widget.task?.projectId)) {
        _message(
          _text(
            'تأكد من بيانات المشروع',
            'Check the selected project',
          ),
        );

        return;
      }

      if (project != null) {
        _activityId = project.activityId;
      }
    }

    if (!_addStep()) return;

    final oldEstimate = widget.task?.estimatedDurationSeconds;

    final estimate = minutes == null
        ? null
        : oldEstimate != null &&
        (oldEstimate + 59) ~/ 60 == minutes
        ? oldEstimate
        : minutes * 60;

    FocusScope.of(context).unfocus();

    final success = await cubit.saveTask(
      id: widget.task?.id,

      request: TaskRequest(
        title: title,

        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),

        priority: _priority,

        goalId: _goalId,

        activityId: _activityId,

        projectId: _projectId,

        scheduledDate: _scheduledDate,

        scheduledTime:
        _scheduledDate == null ? null : _scheduledTime,

        estimatedDurationSeconds: estimate,

        dueAt: _dueAt,

        checklist: _steps
            .map((item) => Map<String, dynamic>.from(item))
            .toList(),
      ),
    );

    if (!mounted || !success) return;

    Navigator.of(context).pop(true);
  }

  Future<void> _pickDate({
    bool deadline = false,
  }) async {
    final current = (deadline ? _dueAt : _scheduledDate) ??
        DateTime.now();

    final date = await showDatePicker(
      context: context,

      initialDate: current,

      firstDate: DateTime(
        current.year < 2000 ? current.year : 2000,
      ),

      lastDate: DateTime(
        current.year > 2100 ? current.year : 2100,
        12,
        31,
      ),
    );

    if (!mounted || date == null) return;

    if (!deadline) {
      setState(() {
        _scheduledDate = date;
      });

      return;
    }

    final time = await showTimePicker(
      context: context,

      initialTime: TimeOfDay.fromDateTime(current),
    );

    if (!mounted || time == null) return;

    setState(() {
      _dueAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final parts = _scheduledTime?.split(':');

    final hour = int.tryParse(parts?.first ?? '');

    final minute = parts != null && parts.length >= 2
        ? int.tryParse(parts[1])
        : null;

    final result = await showTimePicker(
      context: context,

      initialTime: hour != null &&
          hour >= 0 &&
          hour < 24 &&
          minute != null &&
          minute >= 0 &&
          minute < 60
          ? TimeOfDay(hour: hour, minute: minute)
          : TimeOfDay.now(),
    );

    if (!mounted || result == null) return;

    setState(() {
      _scheduledTime =
      '${result.hour.toString().padLeft(2, '0')}:'
          '${result.minute.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _createGoal() async {
    final cubit = context.read<TasksCubit>();

    final goal = await Navigator.of(context).push<GoalModel>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: const GoalEditorScreen(),
        ),
      ),
    );

    if (!mounted || goal == null) return;

    setState(() {
      _goalId = goal.id;
    });
  }

  Widget _dropdown({
    required String label,
    required String? selected,
    required Map<String, String> options,
    required ValueChanged<String?> onChanged,
    bool disabled = false,
  }) {
    final values = <String, String>{
      '': _text('بدون', 'None'),
      ...options,
    };

    if (selected != null) {
      values.putIfAbsent(
        selected,
            () => _text(
          'ارتباط محفوظ غير متاح',
          'Unavailable saved link',
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),

      child: DropdownButtonFormField<String>(
        key: ValueKey((label, selected)),

        initialValue: selected ?? '',

        isExpanded: true,

        decoration: InputDecoration(
          labelText: label,
        ),

        items: [
          for (final entry in values.entries)
            DropdownMenuItem<String>(
              value: entry.key,

              child: Text(
                entry.value,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],

        onChanged: disabled
            ? null
            : (value) {
          setState(() {
            onChanged(value == '' ? null : value);
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final tomorrow = DateTime(
      now.year,
      now.month,
      now.day + 1,
    );

    final localizations = MaterialLocalizations.of(context);

    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        final busy = state.isLoading || state.isSaving;

        final projects = {
          for (final project in _projects.values)
            if (!project.isArchived ||
                project.id == _projectId)
              project.id: project.name,
        };

        final activities = {
          for (final activity in state.activities)
            if (!activity.isArchived ||
                activity.id == _activityId)
              activity.id: activity.name,
        };

        final goals = {
          for (final goal in state.goals)
            if (goal.isActive || goal.id == _goalId)
              goal.id: goal.title,
        };

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _editing
                  ? _text('تعديل المهمة', 'Edit task')
                  : _text('مهمة جديدة', 'New task'),
            ),
          ),

          body: SafeArea(
            child: Column(
              children: [
                if (busy) const LinearProgressIndicator(),

                if (state.errorMessage != null)
                  ListTile(
                    title: Text(
                      state.errorMessage!,

                      style: TextStyle(
                        color: context.colorScheme.error,
                      ),
                    ),

                    trailing: IconButton(
                      onPressed: busy
                          ? null
                          : context.read<TasksCubit>().initialize,

                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ),

                Expanded(
                  child: AbsorbPointer(
                    absorbing: busy,

                    child: ListView(
                      padding: AppSpacing.screenPadding,

                      children: [
                        TextField(
                          controller: _title,

                          autofocus: !_editing,

                          maxLength: 200,

                          textInputAction: TextInputAction.done,

                          onSubmitted: (_) => _save(),

                          style: context.textTheme.titleMedium,

                          decoration: InputDecoration(
                            hintText: _text(
                              'هتشتغل على إيه؟',
                              'What will you work on?',
                            ),

                            counterText: '',

                            prefixIcon: const Icon(
                              Icons.task_alt_rounded,
                            ),
                          ),
                        ),

                        AppSpacing.vertical16,

                        Wrap(
                          spacing: 8,
                          runSpacing: 8,

                          children: [
                            ChoiceChip(
                              label: Text(
                                _text('اليوم', 'Today'),
                              ),

                              selected: DateUtils.isSameDay(
                                _scheduledDate,
                                now,
                              ),

                              onSelected: (_) {
                                setState(() {
                                  _scheduledDate = now;
                                });
                              },
                            ),

                            ChoiceChip(
                              label: Text(
                                _text('بكرة', 'Tomorrow'),
                              ),

                              selected: DateUtils.isSameDay(
                                _scheduledDate,
                                tomorrow,
                              ),

                              onSelected: (_) {
                                setState(() {
                                  _scheduledDate = tomorrow;
                                });
                              },
                            ),

                            ActionChip(
                              avatar: const Icon(
                                Icons.calendar_month_outlined,
                                size: 18,
                              ),

                              label: Text(
                                _scheduledDate == null ||
                                    DateUtils.isSameDay(
                                      _scheduledDate,
                                      now,
                                    ) ||
                                    DateUtils.isSameDay(
                                      _scheduledDate,
                                      tomorrow,
                                    )
                                    ? _text('تاريخ', 'Date')
                                    : localizations.formatShortDate(
                                  _scheduledDate!,
                                ),
                              ),

                              onPressed: () => _pickDate(),
                            ),

                            if (_scheduledDate != null)
                              IconButton(
                                tooltip: _text(
                                  'بدون موعد',
                                  'Unscheduled',
                                ),

                                onPressed: () {
                                  setState(() {
                                    _scheduledDate = null;
                                    _scheduledTime = null;
                                  });
                                },

                                icon: const Icon(
                                  Icons.event_busy_outlined,
                                ),
                              ),
                          ],
                        ),

                        if (_scheduledDate != null)
                          ListTile(
                            contentPadding: EdgeInsets.zero,

                            leading: const Icon(
                              Icons.schedule_rounded,
                            ),

                            title: Text(
                              _scheduledTime ??
                                  _text(
                                    'تحديد ساعة البداية',
                                    'Set start time',
                                  ),
                            ),

                            onTap: _pickTime,

                            trailing: _scheduledTime == null
                                ? null
                                : IconButton(
                              onPressed: () {
                                setState(() {
                                  _scheduledTime = null;
                                });
                              },

                              icon: const Icon(Icons.close),
                            ),
                          ),

                        AppSpacing.vertical12,

                        if (_loadingProjects)
                          const LinearProgressIndicator(),

                        if (_projectsFailed)
                          TextButton.icon(
                            onPressed: _loadProjects,

                            icon: const Icon(Icons.refresh),

                            label: Text(
                              _text(
                                'تعذر تحميل المشاريع، حاول مرة أخرى',
                                'Unable to load projects. Retry',
                              ),
                            ),
                          ),

                        if (projects.isNotEmpty ||
                            _projectId != null)
                          _dropdown(
                            label: _text('المشروع', 'Project'),

                            selected: _projectId,

                            options: projects,

                            disabled: _loadingProjects,

                            onChanged: (value) {
                              if (_projectId != null) {
                                _activityId = null;
                              }

                              _projectId = value;

                              if (value != null) {
                                _activityId =
                                    _projects[value]?.activityId;
                              }
                            },
                          ),

                        _dropdown(
                          label: _text('النشاط', 'Activity'),

                          selected: _activityId,

                          options: activities,

                          disabled: _projectId != null,

                          onChanged: (value) {
                            _activityId = value;
                          },
                        ),

                        if (_projectId != null)
                          Text(
                            _text(
                              'تم ربط المهمة بنشاط المشروع تلقائيًا.',
                              'The project activity is linked automatically.',
                            ),

                            style: context.textTheme.bodySmall,
                          ),

                        AppSpacing.vertical16,

                        ExpansionTile(
                          maintainState: true,

                          initiallyExpanded: _steps.isNotEmpty,

                          tilePadding: EdgeInsets.zero,

                          leading: const Icon(
                            Icons.checklist_rounded,
                          ),

                          title: Text(
                            '${_text("خطوات المهمة", "Checklist")} '
                                '(${_steps.length})',
                          ),

                          children: [
                            for (final entry in _steps.indexed)
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,

                                activeColor: AppColors.success,

                                value: entry.$2['done'] == true,

                                title: Text(
                                  entry.$2['title'].toString(),
                                ),

                                onChanged: (value) {
                                  setState(() {
                                    entry.$2['done'] =
                                        value == true;
                                  });
                                },

                                secondary: IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _steps.removeAt(entry.$1);
                                    });
                                  },

                                  icon: const Icon(
                                    Icons.close_rounded,
                                  ),
                                ),
                              ),

                            TextField(
                              controller: _step,

                              maxLength: 200,

                              onSubmitted: (_) => _addStep(),

                              decoration: InputDecoration(
                                counterText: '',

                                hintText: _text(
                                  'أضف خطوة',
                                  'Add a step',
                                ),

                                suffixIcon: IconButton(
                                  onPressed: _addStep,

                                  icon: const Icon(Icons.add),
                                ),
                              ),
                            ),

                            AppSpacing.vertical16,
                          ],
                        ),

                        ExpansionTile(
                          maintainState: true,

                          initiallyExpanded:
                          _goalId != null || _editing,

                          tilePadding: EdgeInsets.zero,

                          leading: const Icon(
                            Icons.tune_rounded,
                          ),

                          title: Text(
                            _text(
                              'الهدف والمدة والتفاصيل',
                              'Goal, estimate and details',
                            ),
                          ),

                          children: [
                            _dropdown(
                              label: _text('الهدف', 'Goal'),

                              selected: _goalId,

                              options: goals,

                              onChanged: (value) {
                                _goalId = value;
                              },
                            ),

                            Align(
                              alignment:
                              AlignmentDirectional.centerStart,

                              child: TextButton.icon(
                                onPressed: _createGoal,

                                icon: const Icon(Icons.add),

                                label: Text(
                                  _text('هدف جديد', 'New goal'),
                                ),
                              ),
                            ),

                            AppSpacing.vertical8,

                            Wrap(
                              spacing: 8,

                              children: [
                                for (final priority in [
                                  'low',
                                  'medium',
                                  'high',
                                ])
                                  ChoiceChip(
                                    selected:
                                    _priority == priority,

                                    label: Text(
                                      _ar
                                          ? {
                                        'low': 'منخفضة',
                                        'medium': 'متوسطة',
                                        'high': 'مرتفعة',
                                      }[priority]!
                                          : priority,
                                    ),

                                    onSelected: (_) {
                                      setState(() {
                                        _priority = priority;
                                      });
                                    },
                                  ),
                              ],
                            ),

                            AppSpacing.vertical16,

                            TextField(
                              controller: _minutes,

                              keyboardType: TextInputType.number,

                              decoration: InputDecoration(
                                labelText: _text(
                                  'المدة المتوقعة بالدقائق',
                                  'Estimated minutes',
                                ),

                                prefixIcon: const Icon(
                                  Icons.timer_outlined,
                                ),
                              ),
                            ),

                            AppSpacing.vertical16,

                            TextField(
                              controller: _description,

                              maxLines: 3,

                              decoration: InputDecoration(
                                labelText: _text(
                                  'الوصف',
                                  'Description',
                                ),
                              ),
                            ),

                            AppSpacing.vertical8,

                            ListTile(
                              contentPadding: EdgeInsets.zero,

                              leading: const Icon(
                                Icons.alarm_rounded,
                              ),

                              title: Text(
                                _dueAt == null
                                    ? _text(
                                  'آخر موعد',
                                  'Deadline',
                                )
                                    : '${localizations.formatShortDate(_dueAt!)} '
                                    '${TimeOfDay.fromDateTime(_dueAt!).format(context)}',
                              ),

                              onTap: () {
                                _pickDate(deadline: true);
                              },

                              trailing: _dueAt == null
                                  ? null
                                  : IconButton(
                                onPressed: () {
                                  setState(() {
                                    _dueAt = null;
                                  });
                                },

                                icon: const Icon(
                                  Icons.close,
                                ),
                              ),
                            ),
                          ],
                        ),

                        AppSpacing.vertical24,
                      ],
                    ),
                  ),
                ),

                Padding(
                  padding: AppSpacing.cardPadding,

                  child: SizedBox(
                    width: double.infinity,

                    child: FilledButton.icon(
                      onPressed: busy ||
                          !state.isReady ||
                          (_projectId != null &&
                              _loadingProjects)
                          ? null
                          : _save,

                      icon: const Icon(Icons.check_rounded),

                      label: Text(context.l10n.save),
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