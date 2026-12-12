import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';

import '../../../../core/data/models/planner/plan_model.dart';
import '../../../../core/data/models/planner/plan_item_model.dart';
import '../../../../core/data/models/focus/focus_launch_arguments.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/buttons/app_icon_button.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/layout/app_header.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/layout/section_header.dart';
import '../../../../core/widgets/states/empty_state_widget.dart';
import '../../../../core/widgets/feedback/app_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';

import '../../logic/planner_cubit.dart';
import '../../logic/planner_state.dart';

import '../widgets/planner_calendar.dart';
import '../widgets/plan_card.dart';
import '../widgets/plan_timeline.dart';

import 'plan_editor_screen.dart';
import 'plan_item_editor_screen.dart';

import '../../../ai/ui/screens/ai_planning_screen.dart';

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  Future<void> _openPlanEditor(BuildContext context, [PlanModel? plan]) async {
    final cubit = context.read<PlannerCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: PlanEditorScreen(plan: plan),
        ),
      ),
    );
  }

  Future<void> _openItemEditor(
    BuildContext context,
    PlanModel plan, [
    PlanItemModel? item,
  ]) async {
    final cubit = context.read<PlannerCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,

          child: PlanItemEditorScreen(plan: plan, item: item),
        ),
      ),
    );
  }

  Future<void> _openAi(BuildContext context) async {
    final cubit = context.read<PlannerCubit>();

    final generated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            BlocProvider.value(value: cubit, child: const AiPlanningScreen()),
      ),
    );

    if (!context.mounted || generated != true) return;

    AppSnackBar.success(context, 'Your AI plan is ready to review.');
  }

  Future<void> _startFocus(BuildContext context, PlanItemModel item) async {
    final cubit = context.read<PlannerCubit>();

    String? activityId = item.activityId;

    if (activityId == null && item.taskId != null) {
      for (final task in cubit.state.tasks) {
        if (task.id == item.taskId) {
          activityId = task.activityId;
          break;
        }
      }
    }

    await context.push(
      AppRoutes.startFocus,

      extra: FocusLaunchArguments(
        title: item.title,
        activityId: activityId,
        taskId: item.taskId,
        planItemId: item.id,

        durationSeconds: item.scheduledEnd
            .difference(item.scheduledStart)
            .inSeconds,
      ),
    );

    if (!context.mounted || cubit.isClosed) return;

    await cubit.initialize();
  }

  Future<bool> _confirmDelete(BuildContext context, String title) {
    return AppDialog.confirm(
      context,
      title: 'Confirm deletion',
      message: 'Delete "$title"?',
      confirmText: context.l10n.delete,
      cancelText: context.l10n.cancel,
      isDestructive: true,
    );
  }

  Future<void> _deletePlan(BuildContext context, PlanModel plan) async {
    final cubit = context.read<PlannerCubit>();

    final confirmed = await _confirmDelete(context, plan.title);

    if (confirmed && !cubit.isClosed) {
      await cubit.deletePlan(plan.id);
    }
  }

  Future<void> _deleteItem(BuildContext context, PlanItemModel item) async {
    final cubit = context.read<PlannerCubit>();

    final confirmed = await _confirmDelete(context, item.title);

    if (confirmed && !cubit.isClosed) {
      await cubit.deleteItem(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlannerCubit>();

    return BlocBuilder<PlannerCubit, PlannerState>(
      builder: (context, state) {
        final selectedPlan = state.selectedPlan;

        final busy = state.isBusy || !state.isReady;

        final canAddItem =
            !busy &&
            selectedPlan != null &&
            (selectedPlan.isDraft || selectedPlan.isActive);

        return AppScaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: busy
                ? null
                : selectedPlan == null
                ? () => _openPlanEditor(context)
                : canAddItem
                ? () => _openItemEditor(context, selectedPlan)
                : null,

            icon: const Icon(Icons.add),

            label: Text(selectedPlan == null ? 'Plan' : 'Time Block'),
          ),

          body: RefreshIndicator(
            onRefresh: cubit.initialize,

            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.only(bottom: 100),

              children: [
                AppHeader(
                  title: context.l10n.planner,
                  subtitle: 'Make time for what matters.',

                  trailing: AppIconButton(
                    icon: Icons.refresh,
                    tooltip: context.l10n.retry,

                    onPressed: state.isBusy ? null : cubit.initialize,
                  ),
                ),

                AppSpacing.vertical24,

                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'daily', label: Text('Daily')),
                    ButtonSegment(value: 'weekly', label: Text('Weekly')),
                  ],

                  selected: {state.viewMode == 'weekly' ? 'weekly' : 'daily'},

                  onSelectionChanged: state.isBusy
                      ? null
                      : (values) {
                          cubit.changeView(values.first);
                        },
                ),

                AppSpacing.vertical16,

                PlannerCalendar(
                  selectedDate: state.selectedDate,
                  enabled: !state.isBusy,
                  onDateSelected: cubit.selectDate,
                ),

                AppSpacing.vertical24,

                PrimaryButton(
                  text: 'Generate AI Plan',
                  icon: Icons.auto_awesome,

                  onPressed: busy ? null : () => _openAi(context),
                ),

                AppSpacing.vertical12,

                SecondaryButton(
                  text: 'Create Manual Plan',
                  icon: Icons.add,

                  onPressed: busy ? null : () => _openPlanEditor(context),
                ),

                AppSpacing.vertical24,

                if (state.isBusy) const LinearProgressIndicator(),

                if (state.errorMessage != null) ...[
                  AppSpacing.vertical12,

                  AppCard(
                    child: ListTile(
                      title: Text(state.errorMessage!),

                      trailing: IconButton(
                        onPressed: state.isBusy ? null : cubit.initialize,

                        icon: const Icon(Icons.refresh),
                      ),
                    ),
                  ),

                  AppSpacing.vertical16,
                ],

                if (state.visiblePlans.length > 1) ...[
                  DropdownButtonFormField<String>(
                    key: ValueKey(state.selectedPlanId),

                    initialValue:
                        state.visiblePlans.any(
                          (plan) => plan.id == state.selectedPlanId,
                        )
                        ? state.selectedPlanId
                        : null,

                    isExpanded: true,

                    decoration: const InputDecoration(labelText: 'Select plan'),

                    items: state.visiblePlans.map((plan) {
                      return DropdownMenuItem(
                        value: plan.id,

                        child: Text(
                          plan.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),

                    onChanged: busy
                        ? null
                        : (id) {
                            if (id == null) return;

                            cubit.selectPlan(
                              state.visiblePlans.firstWhere(
                                (plan) => plan.id == id,
                              ),
                            );
                          },
                  ),

                  AppSpacing.vertical16,
                ],

                if (selectedPlan != null) ...[
                  PlanCard(
                    plan: selectedPlan,
                    progress: state.progress,
                    plannedMinutes: state.plannedMinutes,
                    completedCount: state.completedCount,

                    totalItems: state.visibleItems
                        .where((item) => !item.isCancelled && !item.isSkipped)
                        .length,

                    isBusy: busy,

                    onEdit: () => _openPlanEditor(context, selectedPlan),

                    onDelete: () => _deletePlan(context, selectedPlan),

                    onStatusChanged: (status) {
                      cubit.setPlanStatus(selectedPlan.id, status);
                    },
                  ),

                  AppSpacing.vertical24,

                  const SectionHeader(title: 'Your Timeline'),

                  AppSpacing.vertical16,

                  PlanTimeline(
                    items: state.visibleItems,

                    isBusy:
                        busy ||
                        (!selectedPlan.isActive && !selectedPlan.isDraft),

                    showDates: state.viewMode == 'weekly',

                    onEdit: (item) =>
                        _openItemEditor(context, selectedPlan, item),

                    onDelete: (item) => _deleteItem(context, item),

                    onStatusChanged: (item, status) {
                      cubit.setItemStatus(item.id, status);
                    },

                    onStartFocus: (item) => _startFocus(context, item),
                  ),
                ] else if (state.isReady && !state.isBusy)
                  EmptyStateWidget(
                    title: 'No plan for this date',
                    description: 'Create your own plan or let Bosla help you.',
                    icon: Icons.calendar_month_outlined,
                    actionText: 'Create Plan',

                    onAction: busy ? null : () => _openPlanEditor(context),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
