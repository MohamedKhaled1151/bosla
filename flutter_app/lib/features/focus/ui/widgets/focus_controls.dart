import 'package:flutter/material.dart';

class FocusControls extends StatelessWidget {
  const FocusControls({
    super.key,
    required this.isPaused,
    required this.isBusy,
    required this.onPause,
    required this.onResume,
    required this.onEnd,
  });

  final bool isPaused;
  final bool isBusy;

  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton.icon(
            onPressed: isBusy
                ? null
                : isPaused
                ? onResume
                : onPause,

            icon: Icon(
              isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            ),

            label: Text(isPaused ? 'Resume Session' : 'Pause Session'),
          ),
        ),

        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: isBusy ? null : onEnd,

            icon: const Icon(Icons.stop_circle_outlined),

            label: const Text('End Session'),
          ),
        ),
      ],
    );
  }
}
