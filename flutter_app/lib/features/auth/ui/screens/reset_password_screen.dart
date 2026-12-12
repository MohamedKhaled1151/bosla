import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/buttons/primary_button.dart';

import '../../logic/reset_password/reset_password_cubit.dart';
import '../../logic/reset_password/reset_password_state.dart';

import '../widgets/auth_header.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/auth_error_message.dart';
import '../widgets/auth_success_dialog.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.email});

  final String email;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();

  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    context.read<ResetPasswordCubit>().resetPassword(
      email: widget.email,
      otp: _otpController.text,
      newPassword: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ResetPasswordCubit, ResetPasswordState>(
      listener: (context, state) {
        if (state is ResetPasswordSuccess) {
          showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) {
              return AuthSuccessDialog(
                title: 'Password updated!',
                message:
                    'Your password has been reset. '
                    'You can now sign in securely.',
                buttonText: 'Continue to Sign In',
                onContinue: () {
                  Navigator.of(dialogContext).pop();
                  context.go(AppRoutes.login);
                },
              );
            },
          );
        }
      },

      builder: (context, state) {
        final isLoading = state is ResetPasswordLoading;
        final isDisabled = isLoading || state is ResetPasswordSuccess;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new),
              onPressed: isDisabled
                  ? null
                  : () => context.go(AppRoutes.forgotPassword),
            ),
          ),

          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24.w),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 16.h),

                    const AuthHeader(
                      title: 'Reset your password',
                      description:
                          'Enter your reset code and '
                          'choose a new secure password.',
                      icon: Icons.shield_outlined,
                    ),

                    SizedBox(height: 16.h),

                    Text(
                      widget.email,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF60A5FA)),
                    ),

                    SizedBox(height: 32.h),

                    const Text('Verification code'),

                    SizedBox(height: 10.h),

                    TextFormField(
                      controller: _otpController,
                      enabled: !isDisabled,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        hintText: 'Enter 6-digit code',
                        counterText: '',
                        prefixIcon: Icon(Icons.pin_outlined),
                      ),
                      validator: (value) {
                        if (!RegExp(r'^[0-9]{6}$').hasMatch(value ?? '')) {
                          return 'Enter a valid 6-digit code';
                        }

                        return null;
                      },
                    ),

                    SizedBox(height: 20.h),

                    AuthTextField(
                      controller: _passwordController,
                      label: 'New password',
                      hint: 'Create a new password',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      validator: Validators.password,
                      enabled: !isDisabled,
                      autofillHints: const [AutofillHints.newPassword],
                    ),

                    SizedBox(height: 20.h),

                    AuthTextField(
                      controller: _confirmPasswordController,
                      label: 'Confirm password',
                      hint: 'Repeat your password',
                      prefixIcon: Icons.lock_outline,
                      isPassword: true,
                      enabled: !isDisabled,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please confirm your password';
                        }

                        if (value != _passwordController.text) {
                          return 'Passwords do not match';
                        }

                        return null;
                      },
                      onFieldSubmitted: (_) => _submit(),
                    ),

                    if (state is ResetPasswordFailure) ...[
                      SizedBox(height: 20.h),
                      AuthErrorMessage(message: state.message),
                    ],

                    SizedBox(height: 32.h),

                    PrimaryButton(
                      text: 'Reset Password',
                      isLoading: isLoading,
                      onPressed: isDisabled ? null : _submit,
                    ),

                    SizedBox(height: 20.h),

                    TextButton(
                      onPressed: isDisabled
                          ? null
                          : () => context.go(AppRoutes.forgotPassword),
                      child: const Text('Request a new code'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
