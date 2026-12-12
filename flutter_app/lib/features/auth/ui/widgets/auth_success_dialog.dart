import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/widgets/buttons/primary_button.dart';

class AuthSuccessDialog extends StatelessWidget {
  const AuthSuccessDialog({
    super.key,
    required this.title,
    required this.message,
    required this.buttonText,
    required this.onContinue,
  });

  final String title;
  final String message;
  final String buttonText;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72.w,
              height: 72.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.green.withValues(alpha: 0.12),
              ),
              child: Icon(
                Icons.check_circle_outline,
                color: Colors.greenAccent,
                size: 40.sp,
              ),
            ),
            SizedBox(height: 24.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            SizedBox(height: 12.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            SizedBox(height: 28.h),
            PrimaryButton(text: buttonText, onPressed: onContinue),
          ],
        ),
      ),
    );
  }
}
