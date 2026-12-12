import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../widgets/auth_header.dart';
import '../widgets/login_form.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 48.h)
                      .clamp(0.0, double.infinity)
                      .toDouble(),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: 24.h),

                    const AuthHeader(
                      title: 'Sign in to Bosla',
                      description: 'Find your focus. Plan around reality.',
                    ),

                    SizedBox(height: 48.h),

                    const LoginForm(),

                    SizedBox(height: 40.h),

                    Text(
                      'B O S L A',
                      style: TextStyle(
                        fontSize: 13.sp,
                        letterSpacing: 5,
                        color: const Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    SizedBox(height: 8.h),

                    Text(
                      'PLAN AROUND REALITY',
                      style: TextStyle(
                        fontSize: 9.sp,
                        letterSpacing: 2,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
