import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';

import '../../../../core/routing/app_routes.dart';

import '../../../../core/data/models/task/task_model.dart';

import '../../../../core/data/models/planner/plan_model.dart';
import '../../../../core/data/models/planner/plan_item_model.dart';

import '../../../../core/data/models/focus/focus_launch_arguments.dart';

import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';

import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/layout/auto_refresh_on_visible.dart';

import '../../../../core/widgets/feedback/app_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';

import '../../../tasks/logic/tasks_cubit.dart';

import '../../../tasks/ui/screens/task_editor_screen.dart';

import '../../../ai/ui/screens/ai_planning_screen.dart';

import '../../logic/planner_cubit.dart';
import '../../logic/planner_state.dart';

import '../widgets/planner_calendar.dart';
import '../widgets/plan_card.dart';
import '../widgets/plan_timeline.dart';
import '../widgets/planner_scheduled_tasks.dart';

import 'plan_editor_screen.dart';
import 'plan_item_editor_screen.dart';

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key});

  bool _arabic(BuildContext context) {
    return Localizations.localeOf(context).languageCode == 'ar';
  }

  Future<void> _openTask(BuildContext context, [TaskModel? task]) async {
    final planner = context.read<PlannerCubit>();

    final tasks = getIt<TasksCubit>();

    final date = planner.state.selectedDate;

    final ar = _arabic(context);

    try {
      await tasks.initialize();

      if (!context.mounted || planner.isClosed) return;

      if (!tasks.state.isReady) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tasks.state.errorMessage ??
                  (ar
                      ? 'تعذر تحميل بيانات المهام'
                      : 'Unable to load task data'),
            ),
          ),
        );

        return;
      }

      final current = task == null
          ? null
          : tasks.state.tasks.where((item) => item.id == task.id).firstOrNull;

      if (task != null && current == null) {
        await planner.initialize();

        return;
      }

      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => BlocProvider.value(
            value: tasks,

            child: TaskEditorScreen(task: current, initialDate: date),
          ),
        ),
      );

      if (!context.mounted || planner.isClosed) return;

      if (saved == true) {
        await planner.initialize();
      }
    } finally {
      await tasks.close();
    }
  }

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

    final ar = _arabic(context);

    final generated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            BlocProvider.value(value: cubit, child: const AiPlanningScreen()),
      ),
    );

    if (!context.mounted || cubit.isClosed || generated != true) {
      return;
    }

    AppSnackBar.success(
      context,

      ar ? 'خطتك جاهزة للمراجعة' : 'Your plan is ready to review.',
    );
  }

  Future<void> _startTask(BuildContext context, TaskModel task) async {
    if (task.isCancelled || task.isCompleted) return;

    final cubit = context.read<PlannerCubit>();

    await context.push(
      AppRoutes.startFocus,

      extra: FocusLaunchArguments(
        title: task.title,

        taskId: task.id,

        activityId: task.activityId,

        projectId: task.projectId,

        durationSeconds: task.estimatedDurationSeconds,

        quickTimer: true,
      ),
    );

    if (context.mounted && !cubit.isClosed) {
      await cubit.initialize();
    }
  }

  Future<void> _startBlock(BuildContext context, PlanItemModel item) async {
    final cubit = context.read<PlannerCubit>();

    final task = cubit.state.tasks
        .where((task) => task.id == item.taskId)
        .firstOrNull;

    if (item.isCancelled ||
        item.isCompleted ||
        item.isSkipped ||
        item.isBreak) {
      return;
    }

    if (task != null && (task.isCompleted || task.isCancelled)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _arabic(context)
                ? 'المهمة المرتبطة مكتملة أو ملغاة'
                : 'The linked task is completed or cancelled.',
          ),
        ),
      );

      return;
    }

    await context.push(
      AppRoutes.startFocus,

      extra: FocusLaunchArguments(
        title: item.title,

        taskId: item.taskId,

        activityId: task?.activityId ?? item.activityId,

        projectId: task?.projectId,

        planItemId: item.id,

        durationSeconds: item.scheduledEnd
            .difference(item.scheduledStart)
            .inSeconds,
      ),
    );

    if (context.mounted && !cubit.isClosed) {
      await cubit.initialize();
    }
  }

  Future<void> _deletePlan(BuildContext context, PlanModel plan) async {
    final cubit = context.read<PlannerCubit>();

    final ar = _arabic(context);

    final confirmed = await AppDialog.confirm(
      context,

      title: ar ? 'حذف الخطة؟' : 'Delete plan?',

      message: ar ? 'هل تريد حذف "${plan.title}"؟' : 'Delete "${plan.title}"?',

      confirmText: context.l10n.delete,

      cancelText: context.l10n.cancel,

      isDestructive: true,
    );

    if (confirmed && !cubit.isClosed) {
      await cubit.deletePlan(plan.id);
    }
  }

  Future<void> _deleteItem(BuildContext context, PlanItemModel item) async {
    final cubit = context.read<PlannerCubit>();

    final ar = _arabic(context);

    final confirmed = await AppDialog.confirm(
      context,

      title: ar ? 'حذف الفترة الزمنية؟' : 'Delete time block?',

      message: ar ? 'هل تريد حذف "${item.title}"؟' : 'Delete "${item.title}"?',

      confirmText: context.l10n.delete,

      cancelText: context.l10n.cancel,

      isDestructive: true,
    );

    if (confirmed && !cubit.isClosed) {
      await cubit.deleteItem(item.id);
    }
  }

  Future<void> _showActions(BuildContext context, PlannerState state) async {
    final ar = _arabic(context);

    final plan = state.selectedPlan;

    final canAddBlock = plan != null && (plan.isActive || plan.isDraft);

    final supportsAi = state.viewMode == 'daily' || state.viewMode == 'weekly';

    final action = await showModalBottomSheet<String>(
      context: context,

      showDragHandle: true,
      useSafeArea: true,

      builder: (sheetContext) {
        return SingleChildScrollView(
          child: Padding(
            padding: AppSpacing.cardPadding,

            child: Column(
              mainAxisSize: MainAxisSize.min,

              children: [
                Text(
                  ar ? 'إضافة إلى الخطة' : 'Add to planner',

                  style: context.textTheme.titleLarge,
                ),

                AppSpacing.vertical16,

                ListTile(
                  leading: const Icon(Icons.task_alt_rounded),

                  title: Text(ar ? 'مهمة جديدة' : 'New task'),

                  subtitle: Text(
                    ar
                        ? 'تحديد مهمة لليوم المختار'
                        : 'Schedule a task for the selected day',
                  ),

                  onTap: () {
                    Navigator.pop(sheetContext, 'task');
                  },
                ),

                if (canAddBlock)
                  ListTile(
                    leading: const Icon(Icons.schedule_rounded),

                    title: Text(ar ? 'فترة زمنية' : 'Time block'),

                    subtitle: Text(
                      ar
                          ? 'تخصيص وقت داخل الخطة الحالية'
                          : 'Reserve time in the current plan',
                      
                    ),

                    onTap: () {
                      Navigator.pop(sheetContext, 'block');
                    },
                  ),

                ListTile(
                  leading: const Icon(Icons.calendar_month_outlined),

                  title: Text(ar ? 'خطة جديدة' : 'New plan'),

                  subtitle: Text(
                    ar
                        ? 'يومية أو أسبوعية أو شهرية أو مخصصة'
                        : 'Daily, weekly, monthly or custom',
                  ),

                  onTap: () {
                    Navigator.pop(sheetContext, 'plan');
                  },
                ),

                if (supportsAi)
                  ListTile(
                    leading: Icon(
                      Icons.auto_awesome_rounded,

                      color: context.colorScheme.primary,
                    ),

                    title: Text(ar ? 'التخطيط الذكي' : 'AI planning'),

                    subtitle: Text(
                      ar
                          ? 'إنشاء خطة يومية أو أسبوعية'
                          : 'Generate a daily or weekly plan',
                    ),

                    onTap: () {
                      Navigator.pop(sheetContext, 'ai');
                    },
                  ),

                AppSpacing.vertical12,
              ],
            ),
          ),
        );
      },
    );

    if (!context.mounted || action == null) return;

    switch (action) {
      case 'task':
        await _openTask(context);
        break;

      case 'block':
        if (plan != null) {
          await _openItemEditor(context, plan);
        }
        break;

      case 'plan':
        await _openPlanEditor(context);
        break;

      case 'ai':
        await _openAi(context);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlannerCubit>();

    final ar = _arabic(context);

    return BlocBuilder<PlannerCubit, PlannerState>(
      builder: (context, state) {
        final plan = state.selectedPlan;

        final busy = state.isBusy || !state.isReady;

        final plans = {for (final item in state.visiblePlans) item.id: item};

        final selectedId = plans.containsKey(state.selectedPlanId)
            ? state.selectedPlanId
            : null;

        return AutoRefreshOnVisible(
          onRefresh: cubit.initialize,

          child: AppScaffold(
            floatingActionButton: FloatingActionButton(
              onPressed: busy ? null : () => _showActions(context, state),

              tooltip: ar ? 'إضافة' : 'Add',

              child: const Icon(Icons.add_rounded),
            ),

            body: RefreshIndicator(
              onRefresh: cubit.initialize,

              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),

                padding: const EdgeInsets.only(bottom: 110),

                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.l10n.planner,

                          style: context.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      TextButton(
                        onPressed: state.isBusy
                            ? null
                            : () {
                                cubit.selectDate(DateTime.now());
                              },

                        child: Text(ar ? 'اليوم' : 'Today'),
                      ),

                      IconButton(
                        onPressed: state.isBusy ? null : cubit.initialize,

                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),

                  AppSpacing.vertical16,

                  PlanPeriodPicker(
                    value: state.viewMode,

                    onChanged: state.isBusy ? null : cubit.changeView,
                  ),

                  AppSpacing.vertical16,

                  if (state.viewMode == 'monthly')
                    AppCard(
                      padding: EdgeInsets.zero,

                      child: IgnorePointer(
                        ignoring: state.isBusy,

                        child: CalendarDatePicker(
                          key: ValueKey(state.selectedDate),

                          initialDate: state.selectedDate,

                          firstDate: DateTime(
                            state.selectedDate.year < 2000
                                ? state.selectedDate.year
                                : 2000,
                          ),

                          lastDate: DateTime(
                            state.selectedDate.year > 2100
                                ? state.selectedDate.year
                                : 2100,
                            12,
                            31,
                          ),

                          onDateChanged: cubit.selectDate,
                        ),
                      ),
                    )
                  else
                    PlannerCalendar(
                      selectedDate: state.selectedDate,

                      enabled: !state.isBusy,

                      onDateSelected: cubit.selectDate,
                    ),

                  AppSpacing.vertical16,

                  if (state.isBusy) ...[
                    const LinearProgressIndicator(),

                    AppSpacing.vertical16,
                  ],

                  if (state.errorMessage != null) ...[
                    AppCard(
                      child: ListTile(
                        title: Text(
                          state.errorMessage!,

                          style: TextStyle(color: context.colorScheme.error),
                        ),

                        trailing: IconButton(
                          onPressed: state.isBusy ? null : cubit.initialize,

                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ),
                    ),

                    AppSpacing.vertical16,
                  ],

                  if (state.viewMode == 'custom' &&
                      plan == null &&
                      state.isReady) ...[
                    AppCard(
                      child: Column(
                        children: [
                          Text(
                            ar
                                ? 'حدد بداية ونهاية خطتك'
                                : 'Choose your plan date range',

                            style: context.textTheme.titleMedium,
                          ),

                          AppSpacing.vertical12,

                          FilledButton.icon(
                            onPressed: busy
                                ? null
                                : () {
                                    _openPlanEditor(context);
                                  },

                            icon: const Icon(Icons.date_range_rounded),

                            label: Text(
                              ar ? 'إنشاء خطة مخصصة' : 'Create custom plan',
                            ),
                          ),
                        ],
                      ),
                    ),

                    AppSpacing.vertical16,
                  ],

                  if (plans.length > 1) ...[
                    DropdownButtonFormField<String>(
                      key: ValueKey(selectedId),

                      initialValue: selectedId,

                      isExpanded: true,

                      decoration: InputDecoration(
                        labelText: ar ? 'اختيار الخطة' : 'Select plan',
                      ),

                      items: [
                        for (final entry in plans.entries)
                          DropdownMenuItem(
                            value: entry.key,

                            child: Text(
                              entry.value.title,

                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],

                      onChanged: busy
                          ? null
                          : (id) {
                              final selected = plans[id];

                              if (selected != null) {
                                cubit.selectPlan(selected);
                              }
                            },
                    ),

                    AppSpacing.vertical16,
                  ],

                  if (plan != null) ...[
                    PlanCard(
                      plan: plan,

                      progress: state.progress,

                      plannedMinutes: state.plannedMinutes,

                      completedCount: state.completedCount,

                      totalItems: state.visibleItems
                          .where((item) => !item.isCancelled && !item.isSkipped)
                          .length,

                      isBusy: busy,

                      onEdit: () {
                        _openPlanEditor(context, plan);
                      },

                      onDelete: () {
                        _deletePlan(context, plan);
                      },

                      onStatusChanged: (status) {
                        cubit.setPlanStatus(plan.id, status);
                      },
                    ),

                    AppSpacing.vertical24,
                  ],

                  if (state.isReady)
                    PlannerScheduledTasks(
                      state: state,

                      onCreate: () {
                        _openTask(context);
                      },

                      onEdit: (task) {
                        _openTask(context, task);
                      },

                      onStart: (task) {
                        _startTask(context, task);
                      },
                    ),

                  if (plan != null) ...[
                    AppSpacing.vertical24,

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ar ? 'الجدول الزمني' : 'Timeline',

                            style: context.textTheme.titleLarge,
                          ),
                        ),

                        if (plan.isActive || plan.isDraft)
                          IconButton(
                            onPressed: busy
                                ? null
                                : () {
                                    _openItemEditor(context, plan);
                                  },

                            icon: const Icon(Icons.add_rounded),
                          ),
                      ],
                    ),

                    AppSpacing.vertical12,

                    PlanTimeline(
                      items: state.visibleItems,

                      isBusy: busy || (!plan.isActive && !plan.isDraft),

                      showDates: state.viewMode != 'daily',

                      onEdit: (item) {
                        _openItemEditor(context, plan, item);
                      },

                      onDelete: (item) {
                        _deleteItem(context, item);
                      },

                      onStatusChanged: (item, status) {
                        cubit.setItemStatus(item.id, status);
                      },

                      onStartFocus: (item) {
                        _startBlock(context, item);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}