import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/models/task/task_model.dart';
import '../../../../core/data/models/focus/focus_launch_arguments.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/feedback/app_dialog.dart';
import '../../../../core/widgets/inputs/app_search_field.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/layout/auto_refresh_on_visible.dart';

import '../../../studio/logic/studio_cubit.dart';
import '../../../studio/logic/studio_state.dart';

import '../../logic/tasks_cubit.dart';
import '../../logic/tasks_state.dart';

import '../widgets/task_card.dart';
import 'task_editor_screen.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  late final StudioCubit _studio;

  String _filter = 'all';
  String _query = '';

  bool _openingSession = false;

  @override
  void initState() {
    super.initState();

    _studio = getIt<StudioCubit>()..load();
  }

  @override
  void dispose() {
    _studio.close();

    super.dispose();
  }

  bool get _arabic {
    return Localizations.localeOf(context).languageCode == 'ar';
  }

  String _text(String english, String arabic) {
    return _arabic ? arabic : english;
  }

  Map<String, String> get _filters {
    return {
      'all': _text('All tasks', 'كل المهام'),
      'today': _text('Today', 'اليوم'),
      'tomorrow': _text('Tomorrow', 'بكرة'),
      'projects': _text('Projects', 'المشاريع'),
      'pending': _text('Pending', 'لم تبدأ'),
      'in_progress': _text('In progress', 'قيد التنفيذ'),
      'completed': _text('Completed', 'المكتملة'),
      'overdue': _text('Overdue', 'المتأخرة'),
      'cancelled': _text('Cancelled', 'الملغاة'),
    };
  }

  Future<void> _refresh() async {
    if (!mounted) return;

    await Future.wait<void>([
      context.read<TasksCubit>().initialize(),
      _studio.load(),
    ]);
  }

  Future<void> _openEditor([TaskModel? task]) async {
    final cubit = context.read<TasksCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: TaskEditorScreen(task: task),
        ),
      ),
    );
  }

  Future<void> _openGoals() async {
    await context.push(AppRoutes.goals);
  }

  Future<void> _startFocus(TaskModel task) async {
    if (_openingSession ||
        task.isCompleted ||
        task.isCancelled) {
      return;
    }

    setState(() {
      _openingSession = true;
    });

    try {
      await context.push(
        AppRoutes.startFocus,
        extra: FocusLaunchArguments(
          title: task.title,
          activityId: task.activityId,
          taskId: task.id,
          projectId: task.projectId,
          durationSeconds: task.estimatedDurationSeconds,
          quickTimer: true,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _openingSession = false;
        });
      }
    }
  }

  Future<void> _delete(TaskModel task) async {
    final cubit = context.read<TasksCubit>();

    final confirmed = await AppDialog.confirm(
      context,
      title: _text('Delete task?', 'حذف المهمة؟'),
      message: _text(
        'Delete "${task.title}" permanently?',
        'هل تريد حذف "${task.title}" نهائيًا؟',
      ),
      confirmText: context.l10n.delete,
      cancelText: context.l10n.cancel,
      isDestructive: true,
    );

    if (confirmed && !cubit.isClosed) {
      await cubit.deleteTask(task.id);
    }
  }

  List<TaskModel> _filteredTasks(
      List<TaskModel> tasks,
      Map<String, String> projects,
      ) {
    final now = DateTime.now();

    final tomorrow = DateTime(
      now.year,
      now.month,
      now.day + 1,
    );

    final query = _query.trim().toLowerCase();

    final result = tasks.where((task) {
      final project = projects[task.projectId] ?? '';

      final matchesSearch =
          task.title.toLowerCase().contains(query) ||
              (task.description ?? '').toLowerCase().contains(query) ||
              project.toLowerCase().contains(query);

      if (!matchesSearch) return false;

      return switch (_filter) {
        'all' => true,

        'today' =>
        !task.isCancelled &&
            DateUtils.isSameDay(task.scheduledDate, now),

        'tomorrow' =>
        !task.isCancelled &&
            DateUtils.isSameDay(task.scheduledDate, tomorrow),

        'projects' => task.projectId != null,

        'overdue' => task.isOverdue,

        _ => task.status == _filter,
      };
    }).toList();

    result.sort((a, b) {
      int rank(TaskModel task) {
        if (task.isCancelled) return 5;
        if (task.isCompleted) return 4;
        if (task.isInProgress) return 0;
        if (DateUtils.isSameDay(task.scheduledDate, now)) {
          return 1;
        }
        if (task.isOverdue) return 2;

        return 3;
      }

      final comparison = rank(a).compareTo(rank(b));

      if (comparison != 0) return comparison;

      final first = a.scheduledDate;
      final second = b.scheduledDate;

      if (first != null && second != null) {
        final dateComparison = first.compareTo(second);

        if (dateComparison != 0) return dateComparison;
      } else if (first != null) {
        return -1;
      } else if (second != null) {
        return 1;
      }

      final timeComparison = (a.scheduledTime ?? '99:99')
          .compareTo(b.scheduledTime ?? '99:99');

      if (timeComparison != 0) return timeComparison;

      return b.createdAt.compareTo(a.createdAt);
    });

    return result;
  }

  Future<void> _showFilters() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
              MediaQuery.sizeOf(sheetContext).height * 0.72,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: AppSpacing.cardPadding,
                  child: Text(
                    _text('Filter tasks', 'تصفية المهام'),
                    style: context.textTheme.titleLarge,
                  ),
                ),

                ..._filters.entries.map((item) {
                  final selected = _filter == item.key;

                  return ListTile(
                    title: Text(item.value),
                    selected: selected,
                    trailing: selected
                        ? Icon(
                      Icons.check_rounded,
                      color: context.colorScheme.primary,
                    )
                        : null,
                    onTap: () {
                      Navigator.pop(sheetContext, item.key);
                    },
                  );
                }),

                AppSpacing.vertical16,
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || selected == null) return;

    setState(() {
      _filter = selected;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TasksCubit>();

    return AutoRefreshOnVisible(
      onRefresh: _refresh,
      child: BlocBuilder<TasksCubit, TasksState>(
        builder: (context, state) {
          final busy = state.isLoading ||
              state.isSaving ||
              !state.isReady ||
              _openingSession;

          return BlocBuilder<StudioCubit, StudioState>(
            bloc: _studio,
            builder: (context, studio) {
              final projects = {
                for (final project in studio.projects)
                  project.id: project.name,
              };

              final tasks = _filteredTasks(
                state.tasks,
                projects,
              );

              return AppScaffold(
                floatingActionButton: FloatingActionButton(
                  tooltip: _text('Add task', 'إضافة مهمة'),
                  onPressed: busy ? null : () => _openEditor(),
                  child: const Icon(Icons.add_rounded),
                ),

                body: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.l10n.tasks,
                            style: context.textTheme.headlineMedium
                                ?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),

                        TextButton.icon(
                          onPressed: busy ? null : _openGoals,
                          icon: const Icon(
                            Icons.flag_outlined,
                            size: 20,
                          ),
                          label: Text(context.l10n.goals),
                        ),
                      ],
                    ),

                    AppSpacing.vertical16,

                    Row(
                      children: [
                        Expanded(
                          child: AppSearchField(
                            hint: _text(
                              'Search tasks or projects',
                              'ابحث عن مهمة أو مشروع',
                            ),
                            onSearch: (value) {
                              if (!mounted) return;

                              setState(() {
                                _query = value;
                              });
                            },
                          ),
                        ),

                        AppSpacing.horizontal8,

                        IconButton.filledTonal(
                          tooltip: _text('Filters', 'الفلاتر'),
                          onPressed: _showFilters,
                          icon: Icon(
                            _filter == 'all'
                                ? Icons.tune_rounded
                                : Icons.filter_alt_rounded,
                          ),
                        ),
                      ],
                    ),

                    AppSpacing.vertical12,

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${_filters[_filter]} (${tasks.length})',
                            style: context.textTheme.titleSmall,
                          ),
                        ),

                        if (_filter != 'all')
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _filter = 'all';
                              });
                            },
                            child: Text(
                              _text('Clear filter', 'إلغاء الفلتر'),
                            ),
                          ),
                      ],
                    ),

                    AppSpacing.vertical12,

                    if (state.isLoading || state.isSaving)
                      const LinearProgressIndicator(),

                    if (state.errorMessage != null)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              state.errorMessage!,
                              style: TextStyle(
                                color: context.colorScheme.error,
                              ),
                            ),
                          ),

                          IconButton(
                            onPressed: state.isLoading ||
                                state.isSaving
                                ? null
                                : _refresh,
                            icon: const Icon(
                              Icons.refresh_rounded,
                            ),
                          ),
                        ],
                      ),

                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _refresh,
                        child: tasks.isEmpty
                            ? _buildEmptyState(state)
                            : ListView.builder(
                          physics:
                          const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(
                            bottom: 100,
                          ),
                          itemCount: tasks.length,
                          itemBuilder: (context, index) {
                            final task = tasks[index];

                            return TaskCard(
                              key: ValueKey(task.id),
                              task: task,
                              isBusy: busy,

                              activityName: state.activityName(
                                task.activityId,
                              ),

                              goalName: state.goalName(
                                task.goalId,
                              ),

                              projectName:
                              projects[task.projectId],

                              onToggle: () {
                                cubit.toggleTaskCompleted(task);
                              },

                              onEdit: () {
                                _openEditor(task);
                              },

                              onDelete: () {
                                _delete(task);
                              },

                              onStatusChanged: (status) {
                                cubit.setTaskStatus(
                                  task.id,
                                  status,
                                );
                              },

                              onStartFocus: () {
                                _startFocus(task);
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(TasksState state) {
    final searching = _query.trim().isNotEmpty ||
        _filter != 'all';

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        AppSpacing.vertical48,

        if (!state.isLoading && state.isReady) ...[
          Icon(
            searching
                ? Icons.search_off_rounded
                : Icons.task_alt_rounded,
            size: 48,
            color: context.colorScheme.onSurfaceVariant,
          ),

          AppSpacing.vertical16,

          Text(
            searching
                ? _text(
              'No matching tasks',
              'لا توجد مهام مطابقة',
            )
                : _text(
              'Start with your first task',
              'ابدأ بأول مهمة ليك',
            ),
            textAlign: TextAlign.center,
            style: context.textTheme.titleMedium,
          ),

          AppSpacing.vertical12,

          if (!searching)
            Center(
              child: TextButton.icon(
                onPressed: state.isSaving
                    ? null
                    : () => _openEditor(),
                icon: const Icon(Icons.add),
                label: Text(
                  _text('Create task', 'إنشاء مهمة'),
                ),
              ),
            ),
        ],
      ],
    );
  }
}