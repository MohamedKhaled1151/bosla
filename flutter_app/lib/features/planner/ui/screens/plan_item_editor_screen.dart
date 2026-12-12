import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/planner/plan_model.dart';
import '../../../../core/data/models/planner/plan_item_model.dart';
import '../../../../core/data/models/planner/plan_item_request.dart';

import '../../logic/planner_cubit.dart';
import '../../logic/planner_state.dart';

class PlanItemEditorScreen extends StatefulWidget {
  const PlanItemEditorScreen({super.key, required this.plan, this.item});

  final PlanModel plan;
  final PlanItemModel? item;

  @override
  State<PlanItemEditorScreen> createState() => _PlanItemEditorScreenState();
}

class _PlanItemEditorScreenState extends State<PlanItemEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;

  late final TextEditingController _description;

  late DateTime _start;
  late DateTime _end;

  late String _type;
  late String _priority;
  late bool _isFixed;

  String? _activityId;
  String? _taskId;

  @override
  void initState() {
    super.initState();

    final item = widget.item;

    final selectedDate = context.read<PlannerCubit>().state.selectedDate;

    final date = widget.plan.containsDate(selectedDate)
        ? selectedDate
        : widget.plan.startDate;

    _title = TextEditingController(text: item?.title ?? '');

    _description = TextEditingController(text: item?.description ?? '');

    _start =
        item?.scheduledStart ?? DateTime(date.year, date.month, date.day, 9);

    _end = item?.scheduledEnd ?? _start.add(const Duration(minutes: 30));

    _type = item?.itemType ?? 'activity';
    _priority = item?.priority ?? 'medium';

    _isFixed = item?.isFixed ?? false;

    _activityId = item?.activityId;
    _taskId = item?.taskId;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();

    super.dispose();
  }

  Future<void> _pickDateTime({required bool start}) async {
    final current = start ? _start : _end;

    final date = await showDatePicker(
      context: context,
      initialDate: widget.plan.containsDate(current)
          ? current
          : widget.plan.startDate,
      firstDate: widget.plan.startDate,
      lastDate: widget.plan.endDate,
    );

    if (!mounted || date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );

    if (!mounted || time == null) return;

    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    setState(() {
      if (start) {
        final previousDuration = _end.difference(_start);

        _start = value;

        _end = value.add(
          previousDuration.inMinutes > 0
              ? previousDuration
              : const Duration(minutes: 30),
        );
      } else {
        _end = value;
      }
    });
  }

  String _formatDateTime(BuildContext context, DateTime date) {
    final l10n = MaterialLocalizations.of(context);

    return '${l10n.formatMediumDate(date)} · '
        '${l10n.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (_type == 'activity' && _activityId == null) {
      return;
    }

    if (_type == 'task' && _taskId == null) {
      return;
    }

    final success = await context.read<PlannerCubit>().saveItem(
      id: widget.item?.id,

      request: PlanItemRequest(
        planId: widget.plan.id,
        title: _title.text,
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        activityId: _activityId,
        taskId: _taskId,
        itemType: _type,
        priority: _priority,
        scheduledStart: _start,
        scheduledEnd: _end,
        isFixed: _isFixed,
      ),
    );

    if (!mounted || !success) return;

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<PlannerCubit, PlannerState>(
      builder: (context, state) {
        final activities = state.activities
            .where((item) => !item.isArchived || item.id == _activityId)
            .toList();

        final tasks = state.tasks
            .where(
              (item) =>
                  (!item.isCompleted && !item.isCancelled) ||
                  item.id == _taskId,
            )
            .toList();

        final activityValue = activities.any((item) => item.id == _activityId)
            ? _activityId
            : null;

        final taskValue = tasks.any((item) => item.id == _taskId)
            ? _taskId
            : null;

        final valid =
            _end.isAfter(_start) &&
            (_type != 'activity' || activityValue != null) &&
            (_type != 'task' || taskValue != null);

        return PopScope(
          canPop: !state.isBusy,

          child: Scaffold(
            appBar: AppBar(
              title: Text(
                widget.item == null ? 'Schedule Time' : 'Edit Time Block',
              ),
            ),

            body: SafeArea(
              child: Form(
                key: _formKey,

                child: ListView(
                  padding: const EdgeInsets.all(24),

                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _type,

                      decoration: const InputDecoration(labelText: 'Item type'),

                      items: const [
                        DropdownMenuItem(
                          value: 'activity',
                          child: Text('Activity'),
                        ),
                        DropdownMenuItem(value: 'task', child: Text('Task')),
                        DropdownMenuItem(value: 'event', child: Text('Event')),
                        DropdownMenuItem(value: 'break', child: Text('Break')),
                      ],

                      onChanged: state.isBusy
                          ? null
                          : (value) {
                              if (value == null) return;

                              setState(() {
                                _type = value;
                                _activityId = null;
                                _taskId = null;
                              });
                            },
                    ),

                    const SizedBox(height: 20),

                    if (_type == 'activity')
                      DropdownButtonFormField<String>(
                        key: ValueKey(activityValue),

                        initialValue: activityValue,

                        isExpanded: true,

                        decoration: const InputDecoration(
                          labelText: 'Select activity',
                        ),

                        items: activities.map((activity) {
                          return DropdownMenuItem(
                            value: activity.id,

                            child: Text(
                              activity.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),

                        onChanged: state.isBusy
                            ? null
                            : (value) {
                                if (value == null) return;

                                final activity = activities.firstWhere(
                                  (item) => item.id == value,
                                );

                                setState(() {
                                  _activityId = value;
                                  _title.text = activity.name;
                                });
                              },
                      ),

                    if (_type == 'task')
                      DropdownButtonFormField<String>(
                        key: ValueKey(taskValue),

                        initialValue: taskValue,

                        isExpanded: true,

                        decoration: const InputDecoration(
                          labelText: 'Select task',
                        ),

                        items: tasks.map((task) {
                          return DropdownMenuItem(
                            value: task.id,

                            child: Text(
                              task.title,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),

                        onChanged: state.isBusy
                            ? null
                            : (value) {
                                if (value == null) return;

                                final task = tasks.firstWhere(
                                  (item) => item.id == value,
                                );

                                setState(() {
                                  _taskId = value;

                                  _activityId = task.activityId;

                                  _title.text = task.title;

                                  _priority = task.priority;

                                  _end = _start.add(
                                    Duration(
                                      seconds:
                                          task.estimatedDurationSeconds ?? 1800,
                                    ),
                                  );
                                });
                              },
                      ),

                    const SizedBox(height: 20),

                    TextFormField(
                      controller: _title,
                      maxLength: 200,
                      enabled: !state.isBusy,

                      decoration: const InputDecoration(labelText: 'Title'),

                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter a title';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _description,
                      maxLines: 3,
                      enabled: !state.isBusy,

                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                      ),
                    ),

                    const SizedBox(height: 24),

                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.schedule),

                        title: const Text('Start time'),

                        subtitle: Text(_formatDateTime(context, _start)),

                        onTap: state.isBusy
                            ? null
                            : () => _pickDateTime(start: true),
                      ),
                    ),

                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.schedule_outlined),

                        title: const Text('End time'),

                        subtitle: Text(_formatDateTime(context, _end)),

                        onTap: state.isBusy
                            ? null
                            : () => _pickDateTime(start: false),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Duration: ${_end.difference(_start).inMinutes} min',

                      style: theme.textTheme.titleMedium,
                    ),

                    const SizedBox(height: 24),

                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'low', label: Text('Low')),
                        ButtonSegment(value: 'medium', label: Text('Medium')),
                        ButtonSegment(value: 'high', label: Text('High')),
                      ],

                      selected: {_priority},

                      onSelectionChanged: state.isBusy
                          ? null
                          : (values) {
                              setState(() {
                                _priority = values.first;
                              });
                            },
                    ),

                    const SizedBox(height: 16),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,

                      title: const Text('Fixed time block'),

                      subtitle: const Text(
                        'Keep this time reserved when planning.',
                      ),

                      value: _isFixed,

                      onChanged: state.isBusy
                          ? null
                          : (value) {
                              setState(() {
                                _isFixed = value;
                              });
                            },
                    ),

                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 12),

                      Text(
                        state.errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],

                    const SizedBox(height: 32),

                    FilledButton(
                      onPressed: state.isBusy || !valid ? null : _save,

                      child: Text(
                        state.isSaving ? 'Saving...' : 'Save Time Block',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
