import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../planner/logic/planner_cubit.dart';
import '../../../planner/logic/planner_state.dart';

class AiPlanningScreen extends StatefulWidget {
  const AiPlanningScreen({super.key});

  @override
  State<AiPlanningScreen> createState() => _AiPlanningScreenState();
}

class _AiPlanningScreenState extends State<AiPlanningScreen> {
  late DateTime _startDate;
  late String _planType;

  @override
  void initState() {
    super.initState();

    final state = context.read<PlannerCubit>().state;

    _startDate = state.selectedDate;
    _planType = state.viewMode;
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

  Future<void> _generate() async {
    final cubit = context.read<PlannerCubit>();

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (context) => AlertDialog(
        title: const Text('Generate AI plan?'),

        content: const Text(
          'Bosla will send your planning request '
          'to the server and reload the saved plans.',
        ),

        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),

            child: const Text('Cancel'),
          ),

          FilledButton(
            onPressed: () => Navigator.pop(context, true),

            child: const Text('Generate'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    final success = await cubit.generateAiPlan(
      startDate: _startDate,
      planType: _planType,
    );

    if (!mounted || !success) return;

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<PlannerCubit, PlannerState>(
      builder: (context, state) {
        return PopScope(
          canPop: !state.isGenerating,

          child: Scaffold(
            appBar: AppBar(title: const Text('AI Planner')),

            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(24),

                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Plan Around Reality.',
                    style: theme.textTheme.headlineMedium,
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    'Let Bosla help you organize your time '
                    'into a meaningful plan.',
                  ),

                  const SizedBox(height: 28),

                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'daily', label: Text('Daily Plan')),
                      ButtonSegment(
                        value: 'weekly',
                        label: Text('Weekly Plan'),
                      ),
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
                        MaterialLocalizations.of(
                          context,
                        ).formatFullDate(_startDate),
                      ),

                      onTap: state.isBusy ? null : _pickDate,
                    ),
                  ),

                  const SizedBox(height: 24),

                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.task_alt),
                          title: const Text('Pending tasks'),
                          trailing: Text(
                            '${state.tasks.where((task) => !task.isCompleted && !task.isCancelled).length}',
                          ),
                        ),

                        ListTile(
                          leading: const Icon(Icons.bolt_outlined),
                          title: const Text('Active activities'),
                          trailing: Text(
                            '${state.activities.where((activity) => !activity.isArchived).length}',
                          ),
                        ),

                        const ListTile(
                          leading: Icon(Icons.cloud_outlined),
                          title: Text('Server-side planning'),
                          subtitle: Text(
                            'Your plan is generated by the Bosla backend.',
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 16),

                    Text(
                      state.errorMessage!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),

                    TextButton(
                      onPressed: state.isBusy
                          ? null
                          : context.read<PlannerCubit>().initialize,

                      child: const Text('Refresh plans'),
                    ),
                  ],

                  const SizedBox(height: 32),

                  if (state.isGenerating) ...[
                    const LinearProgressIndicator(),

                    const SizedBox(height: 16),

                    const Text(
                      'Generating your personalized plan...',

                      textAlign: TextAlign.center,
                    ),
                  ] else
                    FilledButton.icon(
                      onPressed: state.isBusy || !state.isReady
                          ? null
                          : _generate,

                      icon: const Icon(Icons.auto_awesome),

                      label: const Text('Generate AI Plan'),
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
