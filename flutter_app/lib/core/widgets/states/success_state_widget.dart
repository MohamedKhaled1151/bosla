import 'package:flutter/material.dart';

import '../animations/success_animation.dart';

import 'empty_state_widget.dart';

class SuccessStateWidget extends StatelessWidget {
  const SuccessStateWidget({
    super.key,
    required this.title,
    required this.description,
    this.actionText = 'Continue',
    this.onContinue,
  });

  final String title;
  final String description;
  final String actionText;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    return EmptyStateWidget(
      title: title,
      description: description,

      illustration: const SuccessAnimation(),

      actionText: actionText,
      onAction: onContinue,
    );
  }
}
