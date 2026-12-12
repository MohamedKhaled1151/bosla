import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/repositories/auth/auth_repository.dart';

import 'reset_password_state.dart';

class ResetPasswordCubit extends Cubit<ResetPasswordState> {
  ResetPasswordCubit(this._repository) : super(const ResetPasswordInitial());

  final AuthRepository _repository;

  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    if (state is ResetPasswordLoading || state is ResetPasswordSuccess) {
      return;
    }

    emit(const ResetPasswordLoading());

    try {
      await _repository.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );

      if (isClosed) return;

      emit(const ResetPasswordSuccess());
    } on DioException catch (error) {
      if (isClosed) return;

      final message = switch (error.response?.statusCode) {
        400 || 401 => 'Invalid or expired reset code.',
        422 => 'Please check your code and password.',
        429 => 'Too many attempts. Try again later.',
        _ => 'Unable to reset your password. Try again.',
      };

      emit(ResetPasswordFailure(message));
    } catch (_) {
      if (isClosed) return;

      emit(
        const ResetPasswordFailure('Something went wrong. Please try again.'),
      );
    }
  }
}
