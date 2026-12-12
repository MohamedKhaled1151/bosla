import 'package:flutter/material.dart';

import '../../../../core/data/models/focus/focus_session_model.dart';

class SessionHistoryCard extends StatelessWidget {
  const SessionHistoryCard({
    super.key,
    required this.session,
    required this.activityName,
    required this.onTap,
  });

  final FocusSessionModel session;
  final String activityName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final date = session.startedAt.toLocal();

    final formattedDate = MaterialLocalizations.of(
      context,
    ).formatMediumDate(date);

    return Card(
      child: ListTile(
        onTap: onTap,

        leading: CircleAvatar(
          child: Icon(
            session.isFocus ? Icons.center_focus_strong : Icons.timer_outlined,
          ),
        ),

        title: Text(activityName),

        subtitle: Text('$formattedDate · ${session.sessionType}'),

        trailing: Text(session.status, style: theme.textTheme.labelSmall),
      ),
    );
  }
}
