import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';

import '../../../../core/data/models/focus/focus_launch_arguments.dart';
import '../../../../core/data/models/studio/studio_project_model.dart';
import '../../../../core/data/models/task/task_model.dart';

import '../../../../core/routing/app_routes.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';

import '../../../tasks/logic/tasks_cubit.dart';
import '../../../tasks/logic/tasks_state.dart';
import '../../../tasks/ui/screens/task_editor_screen.dart';

import '../../logic/studio_cubit.dart';
import '../../logic/studio_state.dart';

import '../../utils/studio_formatter.dart';
import '../../utils/studio_report.dart';

import 'studio_project_editor_screen.dart';

class StudioProjectDetailsScreen extends StatelessWidget {
  const StudioProjectDetailsScreen({
    super.key,
    required this.projectId,
  });

  final String projectId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<TasksCubit>()..initialize(),

      child: _ProjectDetailsBody(
        projectId: projectId,
      ),
    );
  }
}

class _ProjectDetailsBody extends StatelessWidget {
  const _ProjectDetailsBody({
    required this.projectId,
  });

  final String projectId;

  Future<void> _refresh(BuildContext context) async {
    final studio = context.read<StudioCubit>();

    final tasks = context.read<TasksCubit>();

    await Future.wait<void>([
      studio.load(),
      tasks.initialize(),
    ]);
  }

  Future<void> _editTask(
      BuildContext context,
      StudioProjectModel project, [
        TaskModel? task,
      ]) async {
    final cubit = context.read<TasksCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => BlocProvider.value(
          value: cubit,

          child: TaskEditorScreen(
            task: task,
            initialProject: project,
          ),
        ),
      ),
    );

    if (!context.mounted) return;

    await _refresh(context);
  }

  Future<void> _start(
      BuildContext context,
      StudioProjectModel project, [
        TaskModel? task,
      ]) async {
    await context.push(
      AppRoutes.startFocus,

      extra: FocusLaunchArguments(
        title: task?.title ?? project.name,

        projectId: project.id,

        activityId: task?.activityId ?? project.activityId,

        taskId: task?.id,

        durationSeconds: task?.estimatedDurationSeconds,

        quickTimer: true,
      ),
    );

    if (!context.mounted) return;

    await _refresh(context);
  }

  Future<void> _editProject(
      BuildContext context,
      StudioProjectModel project,
      ) async {
    final cubit = context.read<StudioCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => BlocProvider.value(
          value: cubit,

          child: StudioProjectEditorScreen(
            project: project,
          ),
        ),
      ),
    );

    if (!context.mounted) return;

    await cubit.load();
  }

  Future<void> _archive(
      BuildContext context,
      StudioProjectModel project,
      ) async {
    final saved = await context.read<StudioCubit>().setArchived(
      id: project.id,
      archived: !project.isArchived,
    );

    if (!context.mounted) return;

    if (!saved) {
      context.showSnackBar(
        context.l10n.studioSaveError,
      );
    }
  }

  Future<void> _payment(
      BuildContext context,
      StudioProjectModel project,
      ) async {
    final cubit = context.read<StudioCubit>();

    final value = await showDialog<int>(
      context: context,

      builder: (_) => _PaymentDialog(
        project: project,
      ),
    );

    if (!context.mounted || value == null) return;

    final saved = await cubit.updatePayment(
      id: project.id,
      paidMinor: value,
    );

    if (!context.mounted) return;

    if (!saved) {
      context.showSnackBar(
        context.l10n.studioSaveError,
      );
    }
  }

  Widget _moneyRow(
      BuildContext context,
      String title,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),

      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: context.textTheme.bodyMedium,
            ),
          ),

          AppSpacing.horizontal8,

          Flexible(
            child: Text(
              value,

              textAlign: TextAlign.end,

              style: context.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final ar =
        Localizations.localeOf(context).languageCode == 'ar';

    return BlocBuilder<StudioCubit, StudioState>(
      builder: (context, studio) {
        final matches = studio.projects.where(
              (item) => item.id == projectId,
        );

        if (matches.isEmpty) {
          return Scaffold(
            appBar: AppBar(
              title: Text(l10n.studioTitle),
            ),

            body: Center(
              child: studio.isLoading
                  ? const CircularProgressIndicator()
                  : Text(l10n.studioProjectNotFound),
            ),
          );
        }

        final project = matches.first;

        final busy = studio.isSaving || studio.isLoading;

        String money(int amount) {
          return StudioFormatter.money(
            context,
            amount,
            project.currency,
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(project.name),

            actions: [
              IconButton(
                onPressed: busy
                    ? null
                    : () => _editProject(
                  context,
                  project,
                ),

                icon: const Icon(Icons.edit_outlined),
              ),

              IconButton(
                onPressed: busy
                    ? null
                    : () => StudioReport.share(
                  context,
                  project,
                ),

                icon: const Icon(
                  Icons.ios_share_rounded,
                ),
              ),
            ],
          ),

          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () => _refresh(context),

              child: ListView(
                physics:
                const AlwaysScrollableScrollPhysics(),

                padding: AppSpacing.screenPadding,

                children: [
                  if (busy)
                    const LinearProgressIndicator(),

                  AppCard(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,

                      children: [
                        Icon(
                          Icons.work_outline_rounded,

                          color: context.colorScheme.primary,

                          size: 36,
                        ),

                        AppSpacing.vertical16,

                        Text(
                          project.name,

                          style: context.textTheme.headlineSmall,
                        ),

                        AppSpacing.vertical8,

                        Text(
                          project.clientName,

                          style: context.textTheme.bodyLarge,
                        ),

                        AppSpacing.vertical8,

                        Text(
                          project.activityName,
                        ),

                        AppSpacing.vertical12,

                        Chip(
                          label: Text(
                            project.isArchived
                                ? l10n.studioArchived
                                : l10n.studioActive,
                          ),
                        ),
                      ],
                    ),
                  ),

                  AppSpacing.vertical16,

                  AppCard(
                    child: Column(
                      children: [
                        Text(l10n.studioTrackedTime),

                        AppSpacing.vertical12,

                        Text(
                          StudioFormatter.duration(
                            context,
                            project.trackedSeconds,
                          ),

                          style:
                          context.textTheme.headlineLarge
                              ?.copyWith(
                            fontWeight:
                            FontWeight.bold,
                            color:
                            context.colorScheme.primary,
                          ),
                        ),

                        AppSpacing.vertical16,

                        Text(
                          money(project.totalMinor),

                          style: context.textTheme.titleLarge,
                        ),

                        AppSpacing.vertical24,

                        PrimaryButton(
                          text: l10n.studioStartWork,

                          icon: Icons.play_arrow_rounded,

                          onPressed: busy || project.isArchived
                              ? null
                              : () => _start(context, project),
                        ),
                      ],
                    ),
                  ),

                  AppSpacing.vertical16,

                  // Project Tasks

                  BlocBuilder<TasksCubit, TasksState>(
                    builder: (context, state) {
                      final tasks = state.tasks
                          .where(
                            (task) =>
                        task.projectId == project.id,
                      )
                          .toList();

                      final relevant = tasks
                          .where(
                            (task) => !task.isCancelled,
                      )
                          .toList();

                      final completed = relevant
                          .where(
                            (task) => task.isCompleted,
                      )
                          .length;

                      final progress = relevant.isEmpty
                          ? 0.0
                          : completed / relevant.length;

                      final disabled =
                          busy ||
                              state.isLoading ||
                              state.isSaving ||
                              !state.isReady ||
                              project.isArchived;

                      final linkedSeconds = tasks.fold<int>(
                        0,
                            (total, task) =>
                        total +
                            project.secondsForTask(task.id),
                      );

                      final otherSeconds =
                          project.trackedSeconds -
                              linkedSeconds;

                      return AppCard(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,

                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    ar
                                        ? 'مهام المشروع'
                                        : 'Project tasks',

                                    style:
                                    context.textTheme.titleMedium,
                                  ),
                                ),

                                IconButton(
                                  onPressed: disabled
                                      ? null
                                      : () => _editTask(
                                    context,
                                    project,
                                  ),

                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                  ),
                                ),
                              ],
                            ),

                            if (state.isLoading)
                              const LinearProgressIndicator(),

                            if (state.errorMessage != null)
                              Text(state.errorMessage!),

                            AppSpacing.vertical12,

                            Text(
                              '$completed/${relevant.length}'
                                  ' • ${(progress * 100).round()}%',
                            ),

                            AppSpacing.vertical12,

                            TweenAnimationBuilder<double>(
                              tween: Tween(
                                begin: 0.0,
                                end: progress,
                              ),

                              duration: const Duration(
                                milliseconds: 350,
                              ),

                              builder: (context, value, child) {
                                return LinearProgressIndicator(
                                  value: value,

                                  minHeight: 8,

                                  borderRadius:
                                  BorderRadius.circular(12),
                                );
                              },
                            ),

                            AppSpacing.vertical16,

                            if (tasks.isEmpty && state.isReady)
                              Text(
                                ar
                                    ? 'أضف أول مهمة للمشروع'
                                    : 'Add your first project task.',
                              ),

                            for (final task in tasks) ...[
                              _ProjectTaskTile(
                                project: project,

                                task: task,

                                onEdit: disabled
                                    ? null
                                    : () => _editTask(
                                  context,
                                  project,
                                  task,
                                ),

                                onStart: disabled ||
                                    task.isCompleted ||
                                    task.isCancelled
                                    ? null
                                    : () => _start(
                                  context,
                                  project,
                                  task,
                                ),
                              ),

                              const Divider(),
                            ],

                            if (otherSeconds > 0 &&
                                state.isReady)
                              Text(
                                '${ar ? "وقت إضافي للمشروع" : "Other project time"}'
                                    ' • ${StudioFormatter.duration(context, otherSeconds)}',

                                style: context.textTheme.bodySmall,
                              ),

                            AppSpacing.vertical16,

                            SecondaryButton(
                              text: ar
                                  ? 'إضافة مهمة'
                                  : 'Add task',

                              icon: Icons.add,

                              onPressed: disabled
                                  ? null
                                  : () => _editTask(
                                context,
                                project,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  AppSpacing.vertical16,

                  // Financial Summary

                  AppCard(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,

                      children: [
                        Text(
                          l10n.studioFinancialOverview,

                          style: context.textTheme.titleMedium,
                        ),

                        AppSpacing.vertical16,

                        _moneyRow(
                          context,

                          project.isHourly
                              ? l10n.studioHourlyRate
                              : l10n.studioFixedPrice,

                          money(project.rateMinor),
                        ),

                        _moneyRow(
                          context,
                          l10n.studioProjectValue,
                          money(project.totalMinor),
                        ),

                        _moneyRow(
                          context,
                          l10n.studioReceived,
                          money(project.paidMinor),
                        ),

                        _moneyRow(
                          context,
                          l10n.studioRemaining,
                          money(project.remainingMinor),
                        ),

                        _moneyRow(
                          context,
                          l10n.studioEffectiveRate,

                          project.trackedSeconds > 0
                              ? money(
                            project.effectiveHourlyMinor,
                          )
                              : '—',
                        ),

                        AppSpacing.vertical16,

                        LinearProgressIndicator(
                          value: project.paymentProgress,

                          minHeight: 8,

                          borderRadius:
                          BorderRadius.circular(12),
                        ),

                        AppSpacing.vertical24,

                        PrimaryButton(
                          text: l10n.studioUpdatePayment,

                          icon: Icons.payments_outlined,

                          onPressed: busy
                              ? null
                              : () => _payment(
                            context,
                            project,
                          ),
                        ),
                      ],
                    ),
                  ),

                  AppSpacing.vertical16,

                  SecondaryButton(
                    text: l10n.studioShareReport,

                    icon: Icons.ios_share_rounded,

                    onPressed: busy
                        ? null
                        : () => StudioReport.share(
                      context,
                      project,
                    ),
                  ),

                  AppSpacing.vertical12,

                  SecondaryButton(
                    text: project.isArchived
                        ? l10n.studioRestore
                        : l10n.studioArchive,

                    icon: Icons.archive_outlined,

                    onPressed: busy
                        ? null
                        : () => _archive(
                      context,
                      project,
                    ),
                  ),

                  AppSpacing.vertical12,

                  Text(
                    l10n.studioArchiveHint,

                    style: context.textTheme.bodySmall,
                  ),

                  AppSpacing.vertical24,
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProjectTaskTile extends StatelessWidget {
  const _ProjectTaskTile({
    required this.project,
    required this.task,
    required this.onEdit,
    required this.onStart,
  });

  final StudioProjectModel project;

  final TaskModel task;

  final VoidCallback? onEdit;

  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final earnings = project.earningsForTaskMinor(task.id);

    return ListTile(
      contentPadding: EdgeInsets.zero,

      onTap: onEdit,

      title: Text(
        task.title,

        style: TextStyle(
          decoration: task.isCompleted
              ? TextDecoration.lineThrough
              : TextDecoration.none,
        ),
      ),

      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          AppSpacing.vertical8,

          Text(
            StudioFormatter.duration(
              context,
              project.secondsForTask(task.id),
            ),
          ),

          if (earnings != null)
            Text(
              StudioFormatter.money(
                context,
                earnings,
                project.currency,
              ),

              style: TextStyle(
                color: context.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),

          if (task.checklist.isNotEmpty) ...[
            AppSpacing.vertical8,

            Text(
              '${task.completedChecklistCount}/'
                  '${task.checklistCount}'
                  ' • ${task.checklistPercentage}%',
            ),

            AppSpacing.vertical8,

            LinearProgressIndicator(
              value: task.checklistProgress,
              minHeight: 5,
            ),
          ],
        ],
      ),

      trailing: IconButton(
        onPressed: onStart,

        icon: Icon(
          task.isCompleted
              ? Icons.check_circle_outline
              : Icons.play_circle_outline_rounded,

          size: 32,
        ),
      ),
    );
  }
}

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog({
    required this.project,
  });

  final StudioProjectModel project;

  @override
  State<_PaymentDialog> createState() =>
      _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _amount;

  @override
  void initState() {
    super.initState();

    _amount = TextEditingController(
      text: StudioFormatter.editableAmount(
        widget.project.paidMinor,
      ),
    );
  }

  @override
  void dispose() {
    _amount.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AlertDialog(
      scrollable: true,

      title: Text(l10n.studioUpdatePayment),

      content: Form(
        key: _formKey,

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Text(l10n.studioPaymentHint),

            AppSpacing.vertical16,

            TextFormField(
              controller: _amount,

              keyboardType:
              const TextInputType.numberWithOptions(
                decimal: true,
              ),

              decoration: InputDecoration(
                labelText:
                '${l10n.studioReceived} '
                    '(${widget.project.currency})',
              ),

              validator: (value) {
                final amount = StudioFormatter.parseMinor(
                  value ?? '',
                );

                if (amount == null || amount < 0) {
                  return l10n.studioInvalidAmount;
                }

                return null;
              },
            ),
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },

          child: Text(l10n.cancel),
        ),

        FilledButton(
          onPressed: () {
            if (!(_formKey.currentState?.validate() ??
                false)) {
              return;
            }

            final amount = StudioFormatter.parseMinor(
              _amount.text,
            );

            Navigator.pop(context, amount);
          },

          child: Text(l10n.save),
        ),
      ],
    );
  }
}