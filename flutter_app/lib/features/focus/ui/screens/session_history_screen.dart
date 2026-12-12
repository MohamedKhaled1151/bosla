import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/focus/focus_session_model.dart';

import '../../logic/focus_cubit.dart';
import '../../logic/focus_state.dart';

import '../widgets/session_history_card.dart';
import '../widgets/focus_timer.dart';

class SessionHistoryScreen extends StatelessWidget {
  const SessionHistoryScreen({super.key});

  Future<void> _showDetails(
    BuildContext context,
    FocusSessionModel session,
  ) async {
    final cubit = context.read<FocusCubit>();

    final name = cubit.state.activityName(session.activityId);

    final durationFuture = cubit.getSessionDuration(session);

    await showModalBottomSheet<void>(
      context: context,

      showDragHandle: true,

      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),

            child: FutureBuilder<Duration>(
              future: durationFuture,

              builder: (context, snapshot) {
                return Column(
                  mainAxisSize: MainAxisSize.min,

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      name,

                      style: Theme.of(context).textTheme.headlineSmall,
                    ),

                    const SizedBox(height: 20),

                    Text('Session type: ${session.sessionType}'),

                    Text('Status: ${session.status}'),

                    const SizedBox(height: 16),

                    if (snapshot.connectionState == ConnectionState.waiting)
                      const LinearProgressIndicator()
                    else if (snapshot.hasError)
                      const Text('Unable to load session duration.')
                    else
                      Text(
                        formatFocusTime(snapshot.data!.inSeconds),

                        style: Theme.of(context).textTheme.displaySmall,
                      ),

                    const SizedBox(height: 20),

                    Text('Started: ${session.startedAt.toLocal()}'),

                    if (session.endedAt != null)
                      Text('Ended: ${session.endedAt!.toLocal()}'),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FocusCubit>();

    return BlocBuilder<FocusCubit, FocusState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Session History'),

            actions: [
              IconButton(
                tooltip: 'Refresh',

                onPressed: state.isBusy ? null : cubit.loadHistory,

                icon: const Icon(Icons.refresh),
              ),
            ],
          ),

          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: cubit.loadHistory,

              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),

                padding: const EdgeInsets.all(20),

                children: [
                  if (state.isBusy) const LinearProgressIndicator(),

                  if (state.errorMessage != null) Text(state.errorMessage!),

                  if (state.history.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(40),

                      child: Center(child: Text('No sessions recorded yet.')),
                    ),

                  ...state.history.map(
                    (session) => SessionHistoryCard(
                      session: session,

                      activityName: state.activityName(session.activityId),

                      onTap: () => _showDetails(context, session),
                    ),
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
