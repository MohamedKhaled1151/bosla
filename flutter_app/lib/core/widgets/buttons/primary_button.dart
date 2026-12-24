import 'package:flutter/material.dart';

import '../animations/app_motion.dart';
import '../../constants/app_sizes.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.width = double.infinity,
    this.height = AppSizes.buttonHeight,
  });

  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final enabled = !isLoading && onPressed != null;

    return AnimatedPress(
      enabled: enabled,
      child: SizedBox(
        width: width,
        height: height,
        child: ElevatedButton(
          onPressed: enabled
              ? () {
                  AppMotion.tap();
                  onPressed?.call();
                }
              : null,
          style: isLoading
              ? ElevatedButton.styleFrom(
                  disabledBackgroundColor: colors.primary,
                  disabledForegroundColor: colors.onPrimary,
                )
              : null,
          child: AnimatedSwitcher(
            duration: AppMotion.duration(context),
            child: isLoading
                ? SizedBox(
                    key: const ValueKey('loading'),
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.onPrimary,
                      semanticsLabel: text,
                    ),
                  )
                : Row(
                    key: const ValueKey('content'),
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon),
                        const SizedBox(width: 8),
                      ],
                      Flexible(child: Text(text, textAlign: TextAlign.center)),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
