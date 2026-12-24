import 'package:flutter/material.dart';

import '../animations/app_motion.dart';
import '../../constants/app_sizes.dart';

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.width = double.infinity,
    this.height = AppSizes.buttonHeight,
  });

  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return AnimatedPress(
      enabled: onPressed != null,
      child: SizedBox(
        width: width,
        height: height,
        child: OutlinedButton(
          onPressed: onPressed == null
              ? null
              : () {
                  AppMotion.tap();
                  onPressed?.call();
                },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon), const SizedBox(width: 8)],
              Flexible(child: Text(text, textAlign: TextAlign.center)),
            ],
          ),
        ),
      ),
    );
  }
}
