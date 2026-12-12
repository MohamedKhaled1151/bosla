import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';

import '../widgets/auth_header.dart';
import '../widgets/register_form.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,

      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          tooltip: 'Back to login',
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () {
            context.go(AppRoutes.login);
          },
        ),
      ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,

              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),

              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 32.h)
                      .clamp(0.0, double.infinity)
                      .toDouble(),
                ),

                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const AuthHeader(
                      title: 'Create your account',
                      description:
                          'Start building a better relationship '
                          'with your time.',
                      icon: Icons.person_add_alt_1_outlined,
                    ),

                    SizedBox(height: 36.h),

                    const RegisterForm(),

                    SizedBox(height: 32.h),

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
