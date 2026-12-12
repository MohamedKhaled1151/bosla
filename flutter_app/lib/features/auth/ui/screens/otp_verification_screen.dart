import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/widgets/buttons/primary_button.dart';

import '../../logic/otp/otp_cubit.dart';
import '../../logic/otp/otp_state.dart';

import '../widgets/auth_header.dart';
import '../widgets/auth_error_message.dart';
import '../widgets/auth_success_dialog.dart';

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key, required this.email});

  final String email;

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _otpController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  void _verify() {
    FocusScope.of(context).unfocus();

    context.read<OtpCubit>().verify(
      email: widget.email,
      otp: _otpController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OtpCubit, OtpState>(
      listenWhen: (previous, current) => previous.status != current.status,

      listener: (context, state) {
        if (state.status == OtpStatus.verified) {
          showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) {
              return AuthSuccessDialog(
                title: 'Email verified!',
                message:
                    'Your account is ready. '
                    'Start your journey with Bosla.',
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
        final cubit = context.read<OtpCubit>();

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new),
              onPressed: state.isBusy
                  ? null
                  : () => context.go(AppRoutes.login),
            ),
          ),

          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(24.w),
              child: Column(
                children: [
                  SizedBox(height: 32.h),

                  const AuthHeader(
                    title: 'Verify your email',
                    description:
                        'Enter the 6-digit verification '
                        'code sent to your email.',
                    icon: Icons.mark_email_read_outlined,
                  ),

                  SizedBox(height: 16.h),

                  Text(
                    widget.email,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15.sp,
                      color: const Color(0xFF60A5FA),
                    ),
                  ),

                  SizedBox(height: 40.h),

                  TextField(
                    controller: _otpController,
                    enabled: !state.isBusy,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(
                      fontSize: 28.sp,
                      letterSpacing: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      hintText: '000000',
                      counterText: '',
                    ),
                    onSubmitted: (_) => _verify(),
                    onChanged: (_) => setState(() {}),
                  ),

                  if (state.errorMessage != null) ...[
                    SizedBox(height: 20.h),
                    AuthErrorMessage(message: state.errorMessage!),
                  ],

                  SizedBox(height: 28.h),

                  PrimaryButton(
                    text: 'Verify Email',
                    isLoading: state.status == OtpStatus.verifying,
                    onPressed:
                        state.isBusy ||
                            state.status == OtpStatus.verified ||
                            _otpController.text.length != 6
                        ? null
                        : _verify,
                  ),

                  SizedBox(height: 24.h),

                  Text(
                    "Didn't receive the code?",
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),

                  TextButton(
                    onPressed: state.canResend
                        ? () => cubit.requestCode(widget.email)
                        : null,
                    child: Text(
                      state.remainingSeconds > 0
                          ? 'Resend in ${state.remainingSeconds}s'
                          : state.status == OtpStatus.sending
                          ? 'Sending...'
                          : state.codeRequested
                          ? 'Resend Code'
                          : 'Send Code',
                    ),
                  ),

                  SizedBox(height: 32.h),

                  TextButton(
                    onPressed: state.isBusy
                        ? null
                        : () => context.go(AppRoutes.login),
                    child: const Text('Back to Sign In'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
