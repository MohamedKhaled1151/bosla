import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/task/task_model.dart';
import '../../../../core/data/models/task/task_request.dart';
import '../../../../core/data/models/goal/goal_model.dart';

import '../../logic/tasks_cubit.dart';
import '../../logic/tasks_state.dart';

import '../../../goals/ui/screens/goal_editor_screen.dart';

class TaskEditorScreen extends StatefulWidget {
  const TaskEditorScreen({super.key, this.task, this.initialGoalId});

  final TaskModel? task;
  final String? initialGoalId;

  @override
  State<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends State<TaskEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _duration;

  late String _priority;

  String? _activityId;
  String? _goalId;

  DateTime? _dueAt;

  @override
  void initState() {
    super.initState();

    final task = widget.task;

    _title = TextEditingController(text: task?.title ?? '');

    _description = TextEditingController(text: task?.description ?? '');

    _duration = TextEditingController(
      text: task?.estimatedDurationSeconds == null
          ? ''
          : (task!.estimatedDurationSeconds! / 60).ceil().toString(),
    );

    _priority = task?.priority ?? 'medium';

    _activityId = task?.activityId;

    _goalId = task?.goalId ?? widget.initialGoalId;

    _dueAt = task?.dueAt?.toLocal();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _duration.dispose();

    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();

    final current = _dueAt ?? now;

    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );

    if (!mounted || date == null) return;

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

  Future<void> _createGoal() async {
    final cubit = context.read<TasksCubit>();

    final goal = await Navigator.of(context).push<GoalModel>(
      MaterialPageRoute(
        builder: (_) =>
            BlocProvider.value(value: cubit, child: const GoalEditorScreen()),
      ),
    );

    if (!mounted || goal == null) return;

    setState(() {
      _goalId = goal.id;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final minutes = int.tryParse(_duration.text.trim());

    final success = await context.read<TasksCubit>().saveTask(
      id: widget.task?.id,
      request: TaskRequest(
        title: _title.text,
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        priority: _priority,
        activityId: _activityId,
        goalId: _goalId,
        estimatedDurationSeconds: minutes == null ? null : minutes * 60,
        dueAt: _dueAt,
      ),
    );

    if (!mounted || !success) return;

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        final busy = state.isLoading || state.isSaving;

        final activities = state.activities
            .where((item) => !item.isArchived || item.id == _activityId)
            .toList();

        final goals = state.goals
            .where((item) => item.isActive || item.id == _goalId)
            .toList();

        final activityValue = activities.any((item) => item.id == _activityId)
            ? _activityId!
            : '';

        final goalValue = goals.any((item) => item.id == _goalId)
            ? _goalId!
            : '';

        final missingActivity = _activityId != null && activityValue.isEmpty;

        final missingGoal = _goalId != null && goalValue.isEmpty;

        return PopScope(
          canPop: !state.isSaving,
          child: Scaffold(
            appBar: AppBar(
              title: Text(widget.task == null ? 'Create Task' : 'Edit Task'),
            ),

            body: SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    TextFormField(
                      controller: _title,
                      enabled: !busy,
                      maxLength: 200,
                      decoration: const InputDecoration(
                        labelText: 'Task title',
                        hintText: 'Finish Dashboard UI',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter a task title';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _description,
                      enabled: !busy,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description (optional)',
                      ),
                    ),

                    const SizedBox(height: 24),

                    Text('Priority', style: theme.textTheme.titleMedium),

                    const SizedBox(height: 12),

                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'low', label: Text('Low')),
                        ButtonSegment(value: 'medium', label: Text('Medium')),
                        ButtonSegment(value: 'high', label: Text('High')),
                      ],
                      selected: {_priority},
                      onSelectionChanged: busy
                          ? null
                          : (values) {
                              setState(() {
                                _priority = values.first;
                              });
                            },
                    ),

                    const SizedBox(height: 24),

                    DropdownButtonFormField<String>(
                      key: ValueKey('activity-$activityValue'),
                      initialValue: activityValue,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Activity'),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('No activity'),
                        ),
                        ...activities.map(
                          (item) => DropdownMenuItem(
                            value: item.id,
                            child: Text(
                              item.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: busy
                          ? null
                          : (value) {
                              setState(() {
                                _activityId = value?.isEmpty ?? true
                                    ? null
                                    : value;
                              });
                            },
                    ),

                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Linked goal',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: busy ? null : _createGoal,
                          icon: const Icon(Icons.add),
                          label: const Text('New Goal'),
                        ),
                      ],
                    ),

                    DropdownButtonFormField<String>(
                      key: ValueKey('goal-$goalValue'),
                      initialValue: goalValue,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Goal'),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('No goal'),
                        ),
                        ...goals.map(
                          (item) => DropdownMenuItem(
                            value: item.id,
                            child: Text(
                              item.title,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: busy
                          ? null
                          : (value) {
                              setState(() {
                                _goalId = value?.isEmpty ?? true ? null : value;
                              });
                            },
                    ),

                    if (missingActivity || missingGoal) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'A linked item is unavailable. '
                        'Choose another item or clear the link.',
                      ),
                      TextButton(
                        onPressed: busy
                            ? null
                            : () {
                                setState(() {
                                  if (missingActivity) {
                                    _activityId = null;
                                  }
                                  if (missingGoal) {
                                    _goalId = null;
                                  }
                                });
                              },
                        child: const Text('Clear unavailable links'),
                      ),
                    ],

                    const SizedBox(height: 24),

                    TextFormField(
                      controller: _duration,
                      enabled: !busy,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Estimated duration',
                        suffixText: 'minutes',
                        prefixIcon: Icon(Icons.timer_outlined),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';

                        if (text.isEmpty) return null;

                        final minutes = int.tryParse(text);

                        if (minutes == null ||
                            minutes <= 0 ||
                            minutes > 1000000) {
                          return 'Enter a valid positive duration';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 24),

                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: const Text('Due date'),
                        subtitle: Text(
                          _dueAt == null
                              ? 'No deadline'
                              : '${MaterialLocalizations.of(context).formatMediumDate(_dueAt!)} '
                                    '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(_dueAt!))}',
                        ),
                        onTap: busy ? null : _pickDueDate,
                        trailing: _dueAt == null
                            ? null
                            : IconButton(
                                onPressed: busy
                                    ? null
                                    : () {
                                        setState(() {
                                          _dueAt = null;
                                        });
                                      },
                                icon: const Icon(Icons.close),
                              ),
                      ),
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
                      onPressed:
                          busy ||
                              !state.isReady ||
                              missingActivity ||
                              missingGoal
                          ? null
                          : _save,
                      child: Text(state.isSaving ? 'Saving...' : 'Save Task'),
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
