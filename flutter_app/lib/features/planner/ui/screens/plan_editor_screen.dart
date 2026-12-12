import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/planner/plan_model.dart';
import '../../../../core/data/models/planner/plan_request.dart';

import '../../logic/planner_cubit.dart';
import '../../logic/planner_state.dart';

class PlanEditorScreen extends StatefulWidget {
  const PlanEditorScreen({super.key, this.plan});

  final PlanModel? plan;

  @override
  State<PlanEditorScreen> createState() => _PlanEditorScreenState();
}

class _PlanEditorScreenState extends State<PlanEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _description;

  late String _planType;
  late String _timezone;
  late DateTime _startDate;

  DateTime get _endDate {
    final days = _planType == 'weekly' ? 6 : 0;

    return DateTime(_startDate.year, _startDate.month, _startDate.day + days);
  }

  @override
  void initState() {
    super.initState();

    final state = context.read<PlannerCubit>().state;

    _title = TextEditingController(text: widget.plan?.title ?? '');

    _description = TextEditingController(text: widget.plan?.description ?? '');

    _planType = widget.plan?.planType ?? state.viewMode;

    _timezone = widget.plan?.timezone ?? 'Africa/Cairo';

    _startDate = widget.plan?.startDate ?? state.selectedDate;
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
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (!mounted || date == null) return;

    setState(() {
      _startDate = date;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final result = await context.read<PlannerCubit>().savePlan(
      id: widget.plan?.id,

      request: PlanRequest(
        title: _title.text,
        description: _description.text.trim().isEmpty
            ? null
            : _description.text.trim(),
        planType: _planType,
        startDate: _startDate,
        endDate: widget.plan?.endDate ?? _endDate,
        timezone: _timezone,
      ),
    );

    if (!mounted || result == null) return;

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final localizations = MaterialLocalizations.of(context);

    return BlocBuilder<PlannerCubit, PlannerState>(
      builder: (context, state) {
        return PopScope(
          canPop: !state.isBusy,

          child: Scaffold(
            appBar: AppBar(
              title: Text(widget.plan == null ? 'Create Plan' : 'Edit Plan'),
            ),

            body: SafeArea(
              child: Form(
                key: _formKey,

                child: ListView(
                  padding: const EdgeInsets.all(24),

                  children: [
                    Text(
                      'Plan with purpose.',
                      style: theme.textTheme.headlineMedium,
                    ),

                    const SizedBox(height: 24),

                    TextFormField(
                      controller: _title,
                      maxLength: 200,
                      enabled: !state.isBusy,

                      decoration: const InputDecoration(
                        labelText: 'Plan title',
                        hintText: 'My productive week',
                      ),

                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter a plan title';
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

                    if (widget.plan == null)
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'daily', label: Text('Daily')),
                          ButtonSegment(value: 'weekly', label: Text('Weekly')),
                        ],

                        selected: {_planType},

                        onSelectionChanged: state.isBusy
                            ? null
                            : (values) {
                                setState(() {
                                  _planType = values.first;
                                });
                              },
                      ),

                    const SizedBox(height: 24),

                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.calendar_today_outlined),

                        title: const Text('Start date'),

                        subtitle: Text(
                          localizations.formatMediumDate(_startDate),
                        ),

                        onTap: state.isBusy || widget.plan != null
                            ? null
                            : _pickDate,
                      ),
                    ),

                    Card(
                      child: ListTile(
                        title: const Text('End date'),

                        subtitle: Text(
                          localizations.formatMediumDate(
                            widget.plan?.endDate ?? _endDate,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    DropdownButtonFormField<String>(
                      initialValue: _timezone,

                      decoration: const InputDecoration(labelText: 'Timezone'),

                      items:
                          {
                            _timezone,
                            'Africa/Cairo',
                            'Asia/Riyadh',
                            'Asia/Dubai',
                            'Europe/London',
                            'America/New_York',
                            'UTC',
                          }.map((zone) {
                            return DropdownMenuItem(
                              value: zone,
                              child: Text(zone),
                            );
                          }).toList(),

                      onChanged: state.isBusy || widget.plan != null
                          ? null
                          : (value) {
                              if (value != null) {
                                setState(() {
                                  _timezone = value;
                                });
                              }
                            },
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
                      onPressed: state.isBusy || !state.isReady ? null : _save,

                      child: Text(state.isSaving ? 'Saving...' : 'Save Plan'),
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
