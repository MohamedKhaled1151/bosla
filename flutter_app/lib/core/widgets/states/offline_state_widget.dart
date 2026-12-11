import 'package:flutter/material.dart';
import 'empty_state_widget.dart';

class OfflineStateWidget extends StatelessWidget {
  const OfflineStateWidget({
    super.key,
    required this.onRetry,
    this.title = 'No Internet Connection',
    this.message = 'Check your connection and try again.',
    this.retryText = 'Try Again',
  });

  final VoidCallback onRetry;
  final String title;
  final String message;
  final String retryText;

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      title: title,
      description: message,
      icon: Icons.wifi_off_rounded,
      actionText: retryText,
      onAction: onRetry,
    );
  }
}
