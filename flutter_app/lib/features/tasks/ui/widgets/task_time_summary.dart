
import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';

import '../../../../core/data/models/task/task_model.dart';

import '../../../../core/data/repositories/focus/focus_repository.dart';
import '../../../../core/data/repositories/studio/studio_repository.dart';

import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/indicators/linear_progress.dart';

class TaskTimeSummary extends StatefulWidget {
  const TaskTimeSummary({
    super.key,
    required this.task,
  });

  final TaskModel task;

  @override
  State<TaskTimeSummary> createState() => _TaskTimeSummaryState();
}

class _TaskTimeSummaryState extends State<TaskTimeSummary> {
  late Future<_TaskTimeData> _future;

  @override
  void initState() {
    super.initState();

    _future = _load();
  }

  @override
  void didUpdateWidget(
      covariant TaskTimeSummary oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.task.id != widget.task.id ||
        oldWidget.task.projectId != widget.task.projectId) {
      _future = _load();
    }
  }

  Future<_TaskTimeData> _load() async {
    final task = widget.task;

    final projectId = task.projectId;

    if (projectId != null) {
      final project = await getIt<StudioRepository>()
          .getProject(projectId);

      return _TaskTimeData(
        seconds: project.taskSeconds[task.id] ?? 0,

        projectName: project.name,

        projectSeconds: project.trackedSeconds,

        projectAmount:
        (project.totalMinor / 100).toStringAsFixed(2),

        currency: project.currency,
      );
    }

    final repository = getIt<FocusRepository>();

    const limit = 100;

    var offset = 0;
    var totalSeconds = 0;

    final processed = <String>{};

    while (true) {
      final sessions = await repository.getSessions(
        limit: limit,
        offset: offset,
      );

      for (final session in sessions) {
        if (session.taskId != task.id ||
            !session.isCompleted ||
            session.endedAt == null ||
            !processed.add(session.id)) {
          continue;
        }

        final end = session.endedAt!;

        final pauses = await repository.getPauses(session.id);

        final pausedSeconds = pauses.fold<int>(
          0,
              (sum, pause) => sum + pause.durationSeconds(end),
        );

        final elapsed =
            end.difference(session.startedAt).inSeconds;

        final netSeconds = elapsed - pausedSeconds;

        if (netSeconds > 0) {
          totalSeconds += netSeconds;
        }
      }

      if (sessions.length < limit) break;

      offset += sessions.length;
    }

    return _TaskTimeData(seconds: totalSeconds);
  }

  String _duration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = seconds ~/ 60 % 60;
    final remaining = seconds % 60;

    return [
      hours,
      minutes,
      remaining,
    ].map((value) => value.toString().padLeft(2, '0')).join(':');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;

    final isArabic =
        Localizations.localeOf(context).languageCode == 'ar';

    final estimated = widget.task.estimatedDurationSeconds;

    return AppCard(
      child: FutureBuilder<_TaskTimeData>(
        future: _future,

        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Column(
              children: [
                Text(
                  isArabic
                      ? 'تعذر تحميل الوقت المسجل'
                      : 'Unable to load tracked time',
                ),

                AppSpacing.vertical8,

                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _future = _load();
                    });
                  },

                  icon: const Icon(Icons.refresh_rounded),

                  label: Text(
                    isArabic ? 'إعادة المحاولة' : 'Try again',
                  ),
                ),
              ],
            );
          }

          final data = snapshot.data;

          if (data == null) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: LinearProgressIndicator(),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  Icon(
                    Icons.timer_outlined,
                    color: colors.primary,
                    size: 22,
                  ),

                  AppSpacing.horizontal8,

                  Expanded(
                    child: Text(
                      isArabic ? 'الوقت المسجل' : 'Time tracked',

                      style: context.textTheme.titleMedium,
                    ),
                  ),

                  IconButton(
                    onPressed: () {
                      setState(() {
                        _future = _load();
                      });
                    },

                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 20,
                    ),
                  ),
                ],
              ),

              AppSpacing.vertical16,

              Center(
                child: Directionality(
                  textDirection: TextDirection.ltr,

                  child: Text(
                    _duration(data.seconds),

                    style: context.textTheme.headlineLarge
                        ?.copyWith(
                      fontWeight: FontWeight.w700,

                      fontFeatures: const [
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ),

              if (estimated != null && estimated > 0) ...[
                AppSpacing.vertical16,

                AppLinearProgress(
                  progress: (data.seconds / estimated)
                      .clamp(0.0, 1.0)
                      .toDouble(),

                  color: colors.primary,
                ),

                AppSpacing.vertical8,

                Text(
                  isArabic
                      ? 'الوقت المتوقع ${_duration(estimated)}'
                      : 'Estimated ${_duration(estimated)}',

                  style: context.textTheme.bodySmall,
                ),

                if (data.seconds > estimated) ...[
                  AppSpacing.vertical8,

                  Text(
                    isArabic
                        ? 'تجاوزت التقدير بمقدار ${_duration(data.seconds - estimated)}'
                        : 'Over estimate by ${_duration(data.seconds - estimated)}',

                    style: context.textTheme.bodySmall?.copyWith(
                      color: colors.error,
                    ),
                  ),
                ],
              ],

              if (data.projectName != null) ...[
                AppSpacing.vertical16,

                const Divider(),

                AppSpacing.vertical8,

                Text(
                  data.projectName!,

                  style: context.textTheme.titleMedium,
                ),

                AppSpacing.vertical12,

                _InfoRow(
                  label: isArabic
                      ? 'إجمالي وقت المشروع'
                      : 'Project time',

                  value: _duration(data.projectSeconds ?? 0),
                ),

                AppSpacing.vertical8,

                _InfoRow(
                  label: isArabic
                      ? 'إجمالي قيمة المشروع'
                      : 'Project total',

                  value:
                  '${data.projectAmount} ${data.currency}',
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TaskTimeData {
  const _TaskTimeData({
    required this.seconds,
    this.projectName,
    this.projectSeconds,
    this.projectAmount,
    this.currency,
  });

  final int seconds;

  final String? projectName;
  final int? projectSeconds;
  final String? projectAmount;
  final String? currency;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: context.textTheme.bodyMedium,
          ),
        ),

        AppSpacing.horizontal8,

        Flexible(
          child: Text(
            value,

            textDirection: TextDirection.ltr,

            style: context.textTheme.titleSmall?.copyWith(
              color: context.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}