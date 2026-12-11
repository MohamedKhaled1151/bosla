import 'package:flutter/material.dart';
import 'empty_state_widget.dart';

class ErrorStateWidget extends StatelessWidget {
  const ErrorStateWidget({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.onRetry,
    this.retryText = 'Try Again',
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final String retryText;

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      title: title,
      description: message,
      icon: Icons.error_outline,
      illustration: Icon(
        Icons.error_outline,
        size: 80,
        color: Theme.of(context).colorScheme.error,
      ),
      actionText: retryText,
      onAction: onRetry,
    );
  }
}
