import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../logic/focus_cubit.dart';
import '../../logic/focus_state.dart';

import '../widgets/focus_timer.dart';

class FocusCompleteScreen extends StatelessWidget {
  const FocusCompleteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<FocusCubit, FocusState>(
      builder: (context, state) {
        final session = state.completedSession;

        if (session == null) {
          return const SizedBox.shrink();
        }

        final target = session.targetDurationSeconds;

        final reachedTarget = target != null && state.elapsedSeconds >= target;

        return Scaffold(
          appBar: AppBar(title: const Text('Session Summary')),

          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(24),

              children: [
                const SizedBox(height: 30),

                Icon(
                  session.isCancelled
                      ? Icons.stop_circle_outlined
                      : Icons.check_circle_outline,

                  size: 90,

                  color: theme.colorScheme.primary,
                ),

                const SizedBox(height: 24),

                Text(
                  session.isCancelled ? 'Session ended' : 'Time well spent.',

                  style: theme.textTheme.headlineMedium,

                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 12),

                Text(
                  state.activityName(session.activityId),

                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 32),

                if (state.isBusy) const LinearProgressIndicator(),

                if (state.errorMessage != null)
                  Text(
                    state.errorMessage!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),

                    child: Column(
                      children: [
                        const Text('Tracked Time'),

                        const SizedBox(height: 12),

                        Text(
                          formatFocusTime(state.elapsedSeconds),

                          style: theme.textTheme.displaySmall,
                        ),

                        const Divider(height: 32),

                        ListTile(
                          title: const Text('Paused Time'),

                          trailing: Text(formatFocusTime(state.pausedSeconds)),
                        ),

                        if (target != null)
                          ListTile(
                            title: const Text('Focus Target'),

                            trailing: Text(
                              reachedTarget ? 'Reached' : 'Not reached',
                            ),
                          ),

                        ListTile(
                          title: const Text('Status'),

                          trailing: Text(session.status),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),

                FilledButton(
                  onPressed: state.isBusy
                      ? null
                      : () => Navigator.of(context).pop(),

                  child: const Text('Back to Home'),
                ),

                const SizedBox(height: 12),

                OutlinedButton(
                  onPressed: state.isBusy
                      ? null
                      : context.read<FocusCubit>().dismissSummary,

                  child: const Text('Start Another Session'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
