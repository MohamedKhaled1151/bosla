import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/metric_card.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';

import '../../logic/focus_cubit.dart';
import '../../logic/focus_state.dart';

import '../widgets/focus_timer.dart';
import '../widgets/focus_controls.dart';
import '../widgets/presence_check_dialog.dart';

class ActiveFocusScreen extends StatelessWidget {
  const ActiveFocusScreen({super.key});

  Future<void> _confirmEnd(BuildContext context) async {
    final cubit = context.read<FocusCubit>();

    final result = await showDialog<String>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('End session?'),

          content: const Text('Your tracked time will be saved in Bosla.'),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),

              child: const Text('Keep focusing'),
            ),

            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'cancelled'),

              child: const Text('Cancel session'),
            ),

            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, 'completed'),

              child: Text(context.l10n.done),
            ),
          ],
        );
      },
    );

    if (!context.mounted || cubit.isClosed || result == null) {
      return;
    }

    await cubit.endSession(cancelled: result == 'cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FocusCubit>();

    return BlocBuilder<FocusCubit, FocusState>(
      builder: (context, state) {
        final session = state.session;

        if (session == null) {
          return const SizedBox.shrink();
        }

        final busy = state.isBusy || state.isLoading || !state.isReady;

        return PopScope(
          canPop: !state.isBusy,

          child: AppScaffold(
            appBar: AppBar(
              title: Text(context.l10n.focus),

              actions: [
                IconButton(
                  tooltip: 'Synchronize session',

                  onPressed: state.isBusy || state.isLoading
                      ? null
                      : cubit.initialize,

                  icon: const Icon(Icons.sync),
                ),
              ],
            ),

            body: ListView(
              children: [
                if (busy) const LinearProgressIndicator(),

                AppSpacing.vertical16,

                Center(
                  child: Text(
                    session.isPaused ? 'SESSION PAUSED' : 'SESSION ACTIVE',

                    style: context.textTheme.labelLarge?.copyWith(
                      color: context.colorScheme.primary,
                      letterSpacing: 2,
                    ),
                  ),
                ),

                AppSpacing.vertical16,

                Text(
                  state.activityName(session.activityId),

                  style: context.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),

                AppSpacing.vertical32,

                Center(
                  child: FocusTimer(
                    seconds: session.isFocus
                        ? state.remainingSeconds
                        : state.elapsedSeconds,

                    isFocus: session.isFocus,
                    isPaused: session.isPaused,
                    progress: state.progress,
                  ),
                ),

                if (session.isFocus && state.remainingSeconds == 0) ...[
                  AppSpacing.vertical16,

                  const Text(
                    'Focus target reached. '
                    'Complete your session when ready.',

                    textAlign: TextAlign.center,
                  ),
                ],

                AppSpacing.vertical24,

                Row(
                  children: [
                    Expanded(
                      child: MetricCard(
                        title: 'Focused',

                        value: formatFocusTime(state.elapsedSeconds),

                        icon: Icons.timer_outlined,
                      ),
                    ),

                    AppSpacing.horizontal12,

                    Expanded(
                      child: MetricCard(
                        title: 'Paused',

                        value: formatFocusTime(state.pausedSeconds),

                        icon: Icons.pause_circle_outline,
                      ),
                    ),
                  ],
                ),

                AppSpacing.vertical24,

                if (state.presenceCheck != null) ...[
                  PresenceCheckDialog(
                    check: state.presenceCheck!,
                    isBusy: busy,

                    onConfirm: () {
                      cubit.respondToPresence(true);
                    },

                    onDeny: () {
                      cubit.respondToPresence(false);
                    },
                  ),

                  AppSpacing.vertical24,
                ],

                if (state.errorMessage != null) ...[
                  Text(
                    state.errorMessage!,

                    style: TextStyle(color: context.colorScheme.error),
                  ),

                  TextButton(
                    onPressed: state.isBusy || state.isLoading
                        ? null
                        : cubit.initialize,

                    child: Text(context.l10n.retry),
                  ),
                ],

                FocusControls(
                  isPaused: session.isPaused,
                  isBusy: busy,
                  onPause: cubit.pauseSession,
                  onResume: cubit.resumeSession,

                  onEnd: () => _confirmEnd(context),
                ),

                AppSpacing.vertical16,

                TextButton.icon(
                  onPressed:
                      busy || !session.isRunning || state.presenceCheck != null
                      ? null
                      : cubit.requestPresenceCheck,

                  icon: const Icon(Icons.verified_user_outlined),

                  label: const Text('Check My Presence'),
                ),

                AppSpacing.vertical16,

                const Text(
                  'One thing at a time. Stay on course.',
                  textAlign: TextAlign.center,
                ),

                AppSpacing.vertical24,
              ],
            ),
          ),
        );
      },
    );
  }
}
