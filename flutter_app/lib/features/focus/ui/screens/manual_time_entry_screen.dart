import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/focus/manual_session_request.dart';

import '../../logic/focus_cubit.dart';
import '../../logic/focus_state.dart';

import '../widgets/focus_timer.dart';

class ManualTimeEntryScreen extends StatefulWidget {
  const ManualTimeEntryScreen({super.key});

  @override
  State<ManualTimeEntryScreen> createState() => _ManualTimeEntryScreenState();
}

class _ManualTimeEntryScreenState extends State<ManualTimeEntryScreen> {
  final _notes = TextEditingController();

  String? _activityId;

  DateTime _startedAt = DateTime.now().subtract(const Duration(minutes: 30));

  DateTime _endedAt = DateTime.now();

  @override
  void dispose() {
    _notes.dispose();

    super.dispose();
  }

  Future<void> _pickDateTime({required bool start}) async {
    final current = start ? _startedAt : _endedAt;

    final date = await showDatePicker(
      context: context,

      initialDate: current,

      firstDate: DateTime(2000),

      lastDate: DateTime.now(),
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
        _startedAt = value;
      } else {
        _endedAt = value;
      }
    });
  }

  String _formatDateTime(BuildContext context, DateTime value) {
    final localizations = MaterialLocalizations.of(context);

    return '${localizations.formatMediumDate(value)} '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(value))}';
  }

  Future<void> _save() async {
    if (_activityId == null) return;

    if (!_endedAt.isAfter(_startedAt) || _endedAt.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid start and end time.')),
      );

      return;
    }

    final cubit = context.read<FocusCubit>();

    final success = await cubit.createManualSession(
      ManualSessionRequest(
        activityId: _activityId!,

        startedAt: _startedAt,

        endedAt: _endedAt,

        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      ),
    );

    if (!mounted || !success) return;

    Navigator.of(context).pop();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Time recorded successfully.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FocusCubit, FocusState>(
      builder: (context, state) {
        final activities = state.activities
            .where((item) => !item.isArchived)
            .toList();

        final duration = _endedAt.difference(_startedAt);

        final valid =
            _activityId != null &&
            duration.inSeconds > 0 &&
            !_endedAt.isAfter(DateTime.now());

        return PopScope(
          canPop: !state.isBusy,

          child: Scaffold(
            appBar: AppBar(title: const Text('Manual Time Entry')),

            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(24),

                children: [
                  Text(
                    'Record your time',

                    style: Theme.of(context).textTheme.headlineMedium,
                  ),

                  const SizedBox(height: 8),

                  const Text('Add an activity you completed earlier.'),

                  const SizedBox(height: 24),

                  DropdownButtonFormField<String>(
                    initialValue: _activityId,

                    isExpanded: true,

                    decoration: const InputDecoration(labelText: 'Activity'),

                    items: activities.map((activity) {
                      return DropdownMenuItem<String>(
                        value: activity.id,

                        child: Text(activity.name),
                      );
                    }).toList(),

                    onChanged: state.isBusy
                        ? null
                        : (value) {
                            setState(() {
                              _activityId = value;
                            });
                          },
                  ),

                  const SizedBox(height: 24),

                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.calendar_today),

                      title: const Text('Start time'),

                      subtitle: Text(_formatDateTime(context, _startedAt)),

                      onTap: state.isBusy
                          ? null
                          : () => _pickDateTime(start: true),
                    ),
                  ),

                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.schedule),

                      title: const Text('End time'),

                      subtitle: Text(_formatDateTime(context, _endedAt)),

                      onTap: state.isBusy
                          ? null
                          : () => _pickDateTime(start: false),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    'Duration: '
                    '${formatFocusTime(duration.inSeconds)}',

                    style: Theme.of(context).textTheme.titleLarge,
                  ),

                  const SizedBox(height: 24),

                  TextFormField(
                    controller: _notes,

                    maxLength: 2000,

                    maxLines: 3,

                    enabled: !state.isBusy,

                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                    ),
                  ),

                  if (state.errorMessage != null) Text(state.errorMessage!),

                  const SizedBox(height: 24),

                  FilledButton(
                    onPressed: state.isBusy || !valid ? null : _save,

                    child: Text(state.isBusy ? 'Saving...' : 'Save Time Entry'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
