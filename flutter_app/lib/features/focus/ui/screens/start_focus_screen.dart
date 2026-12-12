import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';

import '../../../../core/data/models/focus/focus_start_request.dart';
import '../../../../core/data/models/focus/focus_launch_arguments.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/buttons/secondary_button.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/layout/app_header.dart';

import '../../logic/focus_cubit.dart';
import '../../logic/focus_state.dart';

import 'active_focus_screen.dart';
import 'focus_complete_screen.dart';
import 'manual_time_entry_screen.dart';
import 'session_history_screen.dart';

class StartFocusScreen extends StatefulWidget {
  const StartFocusScreen({super.key, this.arguments});

  final FocusLaunchArguments? arguments;

  @override
  State<StartFocusScreen> createState() => _StartFocusScreenState();
}

class _StartFocusScreenState extends State<StartFocusScreen>
    with WidgetsBindingObserver {
  late final FocusCubit _cubit;

  String? _activityId;

  String _sessionType = 'focus';

  int _duration = 25;

  @override
  void initState() {
    super.initState();

    _cubit = context.read<FocusCubit>();

    _activityId = widget.arguments?.activityId;

    final seconds = widget.arguments?.durationSeconds;

    if (seconds != null && seconds > 0) {
      _duration = (seconds / 60).ceil().clamp(1, 1440).toInt();
    }

    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _cubit.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _openActivities() async {
    await context.push(AppRoutes.activities);

    if (!mounted) return;

    await _cubit.initialize();
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: _cubit,
          child: const SessionHistoryScreen(),
        ),
      ),
    );
  }

  Future<void> _openManualEntry() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: _cubit,
          child: const ManualTimeEntryScreen(),
        ),
      ),
    );
  }

  Future<void> _start(String activityId) async {
    final arguments = widget.arguments;

    await _cubit.startSession(
      FocusStartRequest(
        activityId: activityId,
        taskId: arguments?.taskId,
        planItemId: arguments?.planItemId,
        sessionType: _sessionType,
        targetDurationSeconds: _sessionType == 'focus' ? _duration * 60 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FocusCubit, FocusState>(
      builder: (context, state) {
        if (state.hasActiveSession) {
          return const ActiveFocusScreen();
        }

        if (state.completedSession != null) {
          return const FocusCompleteScreen();
        }

        final arguments = widget.arguments;

        final activities = state.activities
            .where((item) => !item.isArchived)
            .toList();

        final selected = activities.any((item) => item.id == _activityId)
            ? _activityId
            : null;

        final isBusy = state.isLoading || state.isBusy;

        final activityLocked = arguments?.activityId != null;

        final durations = {15, 25, 50, 90, _duration}.toList()..sort();

        return AppScaffold(
          appBar: AppBar(
            title: Text(context.l10n.startFocus),
            actions: [
              IconButton(
                tooltip: context.l10n.sessions,
                onPressed: isBusy ? null : _openHistory,
                icon: const Icon(Icons.history),
              ),
            ],
          ),

          body: ListView(
            children: [
              Icon(
                Icons.center_focus_strong,
                size: 56,
                color: context.colorScheme.primary,
              ),

              AppSpacing.vertical24,

              const AppHeader(
                title: 'Find your focus.',
                subtitle: 'Choose what deserves your time.',
              ),

              AppSpacing.vertical24,

              if (arguments != null) ...[
                AppCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,

                    leading: Icon(
                      arguments.planItemId != null
                          ? Icons.calendar_month_outlined
                          : Icons.task_alt,
                      color: context.colorScheme.primary,
                    ),

                    title: Text(arguments.title),

                    subtitle: Text(
                      arguments.planItemId != null
                          ? 'Scheduled time block'
                          : 'Linked task',
                    ),
                  ),
                ),

                AppSpacing.vertical24,
              ],

              if (isBusy) const LinearProgressIndicator(),

              if (state.errorMessage != null) ...[
                Text(
                  state.errorMessage!,
                  style: TextStyle(color: context.colorScheme.error),
                ),

                TextButton(
                  onPressed: isBusy ? null : _cubit.initialize,
                  child: Text(context.l10n.retry),
                ),
              ],

              Text(
                context.l10n.activities,
                style: context.textTheme.titleMedium,
              ),

              AppSpacing.vertical12,

              DropdownButtonFormField<String>(
                key: ValueKey(selected),
                initialValue: selected,
                isExpanded: true,

                decoration: const InputDecoration(
                  hintText: 'Select activity',
                  prefixIcon: Icon(Icons.bolt_outlined),
                ),

                items: activities.map((activity) {
                  return DropdownMenuItem<String>(
                    value: activity.id,
                    child: Text(activity.name),
                  );
                }).toList(),

                onChanged: isBusy || activityLocked
                    ? null
                    : (value) {
                        setState(() {
                          _activityId = value;
                        });
                      },
              ),

              if (activityLocked && selected == null && state.isReady) ...[
                AppSpacing.vertical8,

                Text(
                  'The linked activity is unavailable '
                  'or archived. Update it before starting.',
                  style: TextStyle(color: context.colorScheme.error),
                ),
              ],

              TextButton.icon(
                onPressed: isBusy ? null : _openActivities,
                icon: const Icon(Icons.add),
                label: const Text('Manage Activities'),
              ),

              AppSpacing.vertical24,

              Text('Session Type', style: context.textTheme.titleMedium),

              AppSpacing.vertical12,

              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'stopwatch',
                    label: Text('Stopwatch'),
                    icon: Icon(Icons.timer_outlined),
                  ),
                  ButtonSegment(
                    value: 'focus',
                    label: Text('Focus'),
                    icon: Icon(Icons.track_changes),
                  ),
                ],

                selected: {_sessionType},

                onSelectionChanged: isBusy
                    ? null
                    : (values) {
                        setState(() {
                          _sessionType = values.first;
                        });
                      },
              ),

              if (_sessionType == 'focus') ...[
                AppSpacing.vertical24,

                Text('Focus Duration', style: context.textTheme.titleMedium),

                AppSpacing.vertical12,

                Wrap(
                  spacing: 8,
                  runSpacing: 8,

                  children: durations.map((minutes) {
                    return ChoiceChip(
                      label: Text('${minutes}m'),
                      selected: minutes == _duration,

                      onSelected: isBusy
                          ? null
                          : (_) {
                              setState(() {
                                _duration = minutes;
                              });
                            },
                    );
                  }).toList(),
                ),
              ],

              AppSpacing.vertical24,

              const AppCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.verified_user_outlined),
                  title: Text('Smart Presence Check'),
                  subtitle: Text(
                    'Periodic check-ins help you '
                    'stay aware of your focus.',
                  ),
                ),
              ),

              AppSpacing.vertical32,

              PrimaryButton(
                text: _sessionType == 'focus'
                    ? context.l10n.startFocus
                    : 'Start Stopwatch',

                icon: Icons.play_arrow_rounded,
                isLoading: state.isBusy,

                onPressed: isBusy || selected == null || !state.isReady
                    ? null
                    : () => _start(selected),
              ),

              if (arguments == null) ...[
                AppSpacing.vertical12,

                SecondaryButton(
                  text: 'Manual Time Entry',
                  icon: Icons.edit_calendar_outlined,

                  onPressed: isBusy || !state.isReady ? null : _openManualEntry,
                ),
              ],

              AppSpacing.vertical24,
            ],
          ),
        );
      },
    );
  }
}
