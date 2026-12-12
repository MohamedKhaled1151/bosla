import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/buttons/primary_button.dart';

import '../../logic/login/login_cubit.dart';
import '../../logic/login/login_state.dart';

import 'auth_text_field.dart';
import 'auth_error_message.dart';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    final cubit = context.read<LoginCubit>();

    if (cubit.state is LoginLoading || cubit.state is LoginSuccess) {
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    FocusScope.of(context).unfocus();

    cubit.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LoginCubit, LoginState>(
      listener: (context, state) {
        if (state is LoginEmailNotVerified) {
          _passwordController.clear();

          context.push(AppRoutes.otpVerification, extra: state.email);
        }
      },

      builder: (context, state) {
        final isLoading = state is LoginLoading;

        final isDisabled = isLoading || state is LoginSuccess;

        return AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthTextField(
                  controller: _emailController,
                  label: 'Email address',
                  hint: 'you@example.com',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [
                    AutofillHints.email,
                    AutofillHints.username,
                  ],
                  enabled: !isDisabled,
                  validator: Validators.email,
                ),

                SizedBox(height: 22.h),

                AuthTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hint: 'Enter your password',
                  prefixIcon: Icons.lock_outline,
                  isPassword: true,
                  enabled: !isDisabled,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  validator: Validators.loginPassword,
                  onFieldSubmitted: (_) => _submit(),
                ),

                SizedBox(height: 8.h),

                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isDisabled
                        ? null
                        : () {
                            context.push(AppRoutes.forgotPassword);
                          },
                    child: const Text('Forgot password?'),
                  ),
                ),

                if (state is LoginFailure) ...[
                  SizedBox(height: 12.h),

                  AuthErrorMessage(message: state.message),

                  SizedBox(height: 12.h),
                ],

                SizedBox(height: 16.h),

                PrimaryButton(
                  text: 'Sign In',
                  isLoading: isLoading,
                  onPressed: isDisabled ? null : _submit,
                ),

                SizedBox(height: 20.h),

                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      "Don't have an account?",
                      style: Theme.of(context).textTheme.bodySmall,
                    ),

                    TextButton(
                      onPressed: isDisabled
                          ? null
                          : () {
                              context.push(AppRoutes.register);
                            },
                      child: const Text('Create account'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
