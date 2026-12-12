import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/goal/goal_model.dart';
import '../../../../core/data/models/goal/goal_request.dart';

import '../../../tasks/logic/tasks_cubit.dart';
import '../../../tasks/logic/tasks_state.dart';

class GoalEditorScreen extends StatefulWidget {
  const GoalEditorScreen({super.key, this.goal});

  final GoalModel? goal;

  @override
  State<GoalEditorScreen> createState() => _GoalEditorScreenState();
}

class _GoalEditorScreenState extends State<GoalEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _description;

  late String _priority;

  DateTime? _targetDate;

  @override
  void initState() {
    super.initState();

    _title = TextEditingController(text: widget.goal?.title ?? '');

    _description = TextEditingController(text: widget.goal?.description ?? '');

    _priority = widget.goal?.priority ?? 'medium';

    _targetDate = widget.goal?.targetDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();

    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );

    if (!mounted || date == null) return;

    setState(() {
      _targetDate = date;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final goal = await context.read<TasksCubit>().saveGoal(
      id: widget.goal?.id,
      request: GoalRequest(
        title: _title.text,
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        priority: _priority,
        targetDate: _targetDate,
      ),
    );

    if (!mounted || goal == null) return;

    Navigator.of(context).pop(goal);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<TasksCubit, TasksState>(
      builder: (context, state) {
        final busy = state.isLoading || state.isSaving;

        return PopScope(
          canPop: !state.isSaving,

          child: Scaffold(
            appBar: AppBar(
              title: Text(widget.goal == null ? 'Create Goal' : 'Edit Goal'),
            ),

            body: SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Icon(
                      Icons.track_changes,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Choose your direction.',
                      style: theme.textTheme.headlineMedium,
                    ),

                    const SizedBox(height: 8),

                    const Text('Define what you want to achieve.'),

                    const SizedBox(height: 28),

                    TextFormField(
                      controller: _title,
                      enabled: !busy,
                      maxLength: 200,
                      decoration: const InputDecoration(
                        labelText: 'Goal title',
                        hintText: 'Master Flutter Development',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter a goal title';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _description,
                      enabled: !busy,
                      maxLines: 4,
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

                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.calendar_today_outlined),
                        title: const Text('Target date'),
                        subtitle: Text(
                          _targetDate == null
                              ? 'No deadline'
                              : MaterialLocalizations.of(
                                  context,
                                ).formatMediumDate(_targetDate!),
                        ),
                        onTap: busy ? null : _pickDate,
                        trailing: _targetDate == null
                            ? null
                            : IconButton(
                                onPressed: busy
                                    ? null
                                    : () {
                                        setState(() {
                                          _targetDate = null;
                                        });
                                      },
                                icon: const Icon(Icons.close),
                              ),
                      ),
                    ),

                    if (state.errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        state.errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],

                    const SizedBox(height: 32),

                    FilledButton(
                      onPressed: busy || !state.isReady ? null : _save,
                      child: Text(state.isSaving ? 'Saving...' : 'Save Goal'),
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
