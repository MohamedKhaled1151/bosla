import 'package:flutter/material.dart';

import '../../../../core/data/models/focus/presence_check_model.dart';

class PresenceCheckDialog extends StatelessWidget {
  const PresenceCheckDialog({
    super.key,
    required this.check,
    required this.isBusy,
    required this.onConfirm,
    required this.onDeny,
  });

  final PresenceCheckModel check;

  final bool isBusy;

  final VoidCallback onConfirm;
  final VoidCallback onDeny;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final remaining = check.expiresAt
        .difference(DateTime.now().toUtc())
        .inSeconds;

    return Card(
      color: theme.colorScheme.primaryContainer,

      child: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            const Icon(Icons.verified_user_outlined, size: 36),

            const SizedBox(height: 12),

            Text('Still on track?', style: theme.textTheme.titleLarge),

            const SizedBox(height: 8),

            const Text(
              'Are you still working on your activity?',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            Text(
              remaining > 0 ? '$remaining seconds remaining' : 'Check expired',
            ),

            const SizedBox(height: 16),

            FilledButton(
              onPressed: isBusy || remaining <= 0 ? null : onConfirm,

              child: const Text('Yes, I am focused'),
            ),

            TextButton(
              onPressed: isBusy || remaining <= 0 ? null : onDeny,

              child: const Text('No, I got distracted'),
            ),
          ],
        ),
      ),
    );
  }
}
