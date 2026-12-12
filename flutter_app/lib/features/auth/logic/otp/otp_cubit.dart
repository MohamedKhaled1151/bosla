import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/repositories/auth/auth_repository.dart';

import 'otp_state.dart';

class OtpCubit extends Cubit<OtpState> {
  OtpCubit(this._repository) : super(const OtpState());

  final AuthRepository _repository;

  static const int resendCooldown = 60;

  Timer? _timer;

  Future<void> requestCode(String email) async {
    if (!state.canResend) return;

    emit(state.copyWith(status: OtpStatus.sending));

    try {
      await _repository.requestEmailVerification(email);

      if (isClosed) return;

      emit(
        state.copyWith(
          status: OtpStatus.ready,
          codeRequested: true,
          remainingSeconds: resendCooldown,
        ),
      );

      _startTimer();
    } on DioException catch (error) {
      if (isClosed) return;

      emit(
        state.copyWith(
          status: OtpStatus.failure,
          errorMessage: _handleError(error),
        ),
      );
    } catch (_) {
      if (isClosed) return;

      emit(
        state.copyWith(
          status: OtpStatus.failure,
          errorMessage: 'Unable to request a verification code.',
        ),
      );
    }
  }

  Future<void> verify({required String email, required String otp}) async {
    if (state.isBusy || state.status == OtpStatus.verified) {
      return;
    }

    if (!RegExp(r'^[0-9]{6}$').hasMatch(otp)) {
      emit(
        state.copyWith(
          status: OtpStatus.failure,
          errorMessage: 'Enter a valid 6-digit code.',
        ),
      );
      return;
    }

    emit(state.copyWith(status: OtpStatus.verifying));

    try {
      final response = await _repository.verifyEmail(email: email, otp: otp);

      if (isClosed) return;

      if (!response.verified) {
        emit(
          state.copyWith(
            status: OtpStatus.failure,
            errorMessage: 'Email verification was unsuccessful.',
          ),
        );
        return;
      }

      _timer?.cancel();

      emit(state.copyWith(status: OtpStatus.verified, remainingSeconds: 0));
    } on DioException catch (error) {
      if (isClosed) return;

      emit(
        state.copyWith(
          status: OtpStatus.failure,
          errorMessage: _handleError(error),
        ),
      );
    } catch (_) {
      if (isClosed) return;

      emit(
        state.copyWith(
          status: OtpStatus.failure,
          errorMessage: 'Verification failed. Try again.',
        ),
      );
    }
  }

  void _startTimer() {
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }

      final remaining = state.remainingSeconds - 1;

      emit(
        state.copyWith(
          remainingSeconds: remaining > 0 ? remaining : 0,
          errorMessage: state.errorMessage,
        ),
      );

      if (remaining <= 0) {
        timer.cancel();
      }
    });
  }

  String _handleError(DioException error) {
    switch (error.response?.statusCode) {
      case 400:
      case 401:
      case 422:
        return 'Invalid or expired verification code.';

      case 429:
        return 'Too many attempts. Try again later.';
    }

    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return 'Unable to connect to the server.';
    }

    return 'Unable to complete verification. Try again.';
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
