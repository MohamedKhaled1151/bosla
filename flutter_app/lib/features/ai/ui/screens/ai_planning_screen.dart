import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_durations.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/themes/app_radius.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/layout/app_header.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/feedback/app_dialog.dart';

import '../../../planner/logic/planner_cubit.dart';
import '../../../planner/logic/planner_state.dart';

class AiPlanningScreen extends StatefulWidget {
  const AiPlanningScreen({super.key});

  @override
  State<AiPlanningScreen> createState() =>
      _AiPlanningScreenState();
}

class _AiPlanningScreenState extends State<AiPlanningScreen> {
  late DateTime _startDate;
  late String _planType;

  bool _generated = false;
  String? _generatedPlanId;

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

    final confirmed = await AppDialog.confirm(
      context,
      title: 'Generate AI plan?',
      message:
      'Bosla will generate and save a plan '
          'using your available planning data.',
      confirmText: 'Generate',
      cancelText: context.l10n.cancel,
    );

    if (!mounted || !confirmed || cubit.isClosed) {
      return;
    }

    final previousIds = cubit.state.plans
        .map((plan) => plan.id)
        .toSet();

    final success = await cubit.generateAiPlan(
      startDate: _startDate,
      planType: _planType,
    );

    if (!mounted || !success || cubit.isClosed) {
      return;
    }

    final generatedPlans = cubit.state.plans
        .where(
          (plan) =>
      !previousIds.contains(plan.id) &&
          plan.planType == _planType &&
          plan.containsDate(_startDate),
    )
        .toList();

    setState(() {
      _generated = true;

      _generatedPlanId = generatedPlans.length == 1
          ? generatedPlans.first.id
          : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    return BlocBuilder<PlannerCubit, PlannerState>(
      builder: (context, state) {
        return PopScope(
          canPop: !state.isGenerating,

          child: AppScaffold(
            appBar: AppBar(
              title: const Text('AI Planner'),
            ),

            body: AnimatedSwitcher(
              duration: AppDurations.normal,

              child: _generated
                  ? _buildReview(state)
                  : ListView(
                key: const ValueKey('configuration'),

                children: [
                  Center(
                    child: Container(
                      width: 90,
                      height: 90,

                      decoration: BoxDecoration(
                        color: colors.primaryContainer,

                        borderRadius:
                        AppRadius.cardRadius,
                      ),

                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: 48,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ),

                  AppSpacing.vertical24,

                  const AppHeader(
                    title: 'Plan Around Reality.',
                    subtitle:
                    'Build a plan around your '
                        'activities and priorities.',
                  ),

                  AppSpacing.vertical24,

                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'daily',
                        label: Text('Daily'),
                        icon: Icon(Icons.today_rounded),
                      ),

                      ButtonSegment(
                        value: 'weekly',
                        label: Text('Weekly'),
                        icon: Icon(
                          Icons.calendar_view_week,
                        ),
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

                  AppSpacing.vertical24,

                  AppCard(
                    onTap: state.isBusy
                        ? null
                        : _pickDate,

                    child: ListTile(
                      contentPadding: EdgeInsets.zero,

                      leading: Icon(
                        Icons.calendar_month_outlined,
                        color: colors.primary,
                      ),

                      title: const Text('Start date'),

                      subtitle: Text(
                        MaterialLocalizations.of(context)
                            .formatFullDate(_startDate),
                      ),

                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                      ),
                    ),
                  ),

                  AppSpacing.vertical16,

                  AppCard(
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,

                          leading: const Icon(
                            Icons.task_alt_rounded,
                          ),

                          title: const Text(
                            'Pending tasks',
                          ),

                          trailing: Text(
                            '${state.tasks.where(
                                  (task) =>
                              !task.isCompleted &&
                                  !task.isCancelled,
                            ).length}',
                          ),
                        ),

                        const Divider(),

                        ListTile(
                          contentPadding: EdgeInsets.zero,

                          leading: const Icon(
                            Icons.bolt_outlined,
                          ),

                          title: const Text(
                            'Active activities',
                          ),

                          trailing: Text(
                            '${state.activities.where(
                                  (activity) =>
                              !activity.isArchived,
                            ).length}',
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (state.errorMessage != null) ...[
                    AppSpacing.vertical16,

                    Text(
                      state.errorMessage!,

                      style: TextStyle(
                        color: colors.error,
                      ),
                    ),

                    TextButton(
                      onPressed: state.isBusy
                          ? null
                          : context
                          .read<PlannerCubit>()
                          .initialize,

                      child: const Text('Refresh plans'),
                    ),
                  ],

                  AppSpacing.vertical32,

                  if (state.isGenerating) ...[
                    const LinearProgressIndicator(),

                    AppSpacing.vertical16,

                    const Text(
                      'Building your plan...',
                      textAlign: TextAlign.center,
                    ),

                    AppSpacing.vertical24,
                  ],

                  PrimaryButton(
                    text: 'Generate AI Plan',

                    icon: Icons.auto_awesome_rounded,

                    isLoading: state.isGenerating,

                    onPressed: state.isBusy ||
                        !state.isReady
                        ? null
                        : _generate,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildReview(PlannerState state) {
    final colors = context.colorScheme;

    final matchingPlans = state.plans
        .where(
          (plan) => plan.id == _generatedPlanId,
    )
        .toList();

    final plan = matchingPlans.length == 1
        ? matchingPlans.first
        : null;

    final items = plan == null
        ? state.visibleItems.take(0).toList()
        : state.itemsForPlan(plan.id);

    final plannedMinutes = items
        .where(
          (item) => !item.isCancelled && !item.isSkipped,
    )
        .fold<int>(
      0,
          (sum, item) => sum + item.durationMinutes,
    );

    return ListView(
      key: const ValueKey('review'),

      children: [
        Icon(
          Icons.check_circle_outline_rounded,
          size: 80,
          color: colors.primary,
        ),

        AppSpacing.vertical24,

        Text(
          'Your plan is ready!',
          textAlign: TextAlign.center,
          style: context.textTheme.headlineMedium,
        ),

        AppSpacing.vertical24,

        if (plan != null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  plan.title,
                  style: context.textTheme.titleLarge,
                ),

                AppSpacing.vertical16,

                Text('Time blocks: ${items.length}'),

                AppSpacing.vertical8,

                Text(
                  'Planned time: '
                      '${plannedMinutes ~/ 60}h '
                      '${plannedMinutes % 60}m',
                ),

                AppSpacing.vertical16,

                const Divider(),

                for (final item in items.take(8))
                  ListTile(
                    contentPadding: EdgeInsets.zero,

                    leading: Icon(
                      item.isBreak
                          ? Icons.coffee_outlined
                          : Icons.schedule_rounded,

                      color: colors.primary,
                    ),

                    title: Text(item.title),

                    subtitle: Text(
                      '${MaterialLocalizations.of(context)
                          .formatShortDate(item.scheduledStart)}'
                          ' · '
                          '${MaterialLocalizations.of(context)
                          .formatTimeOfDay(
                        TimeOfDay.fromDateTime(
                          item.scheduledStart,
                        ),
                      )}',
                    ),

                    trailing: Text(
                      '${item.durationMinutes}m',
                    ),
                  ),

                if (items.length > 8)
                  Text(
                    '${items.length - 8} more time blocks '
                        'in your planner.',
                  ),
              ],
            ),
          )
        else
          const AppCard(
            child: Text(
              'Your generated plans are saved. '
                  'Open the planner to review them.',
            ),
          ),

        AppSpacing.vertical32,

        PrimaryButton(
          text: 'Open Planner',
          icon: Icons.arrow_forward_rounded,

          onPressed: () {
            Navigator.of(context).pop(true);
          },
        ),
      ],
    );
  }
}