import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/repositories/auth/auth_repository.dart';

import 'forgot_password_state.dart';

class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  ForgotPasswordCubit(this._repository) : super(const ForgotPasswordInitial());

  final AuthRepository _repository;

  Future<void> requestReset(String email) async {
    if (state is ForgotPasswordLoading || state is ForgotPasswordSuccess) {
      return;
    }

    emit(const ForgotPasswordLoading());

    try {
      await _repository.forgotPassword(email.trim());

      if (isClosed) return;

      emit(ForgotPasswordSuccess(email.trim()));
    } on DioException catch (error) {
      if (isClosed) return;

      final message = switch (error.response?.statusCode) {
        422 => 'Please enter a valid email address.',
        429 => 'Too many requests. Try again later.',
        _ => 'Unable to request a reset code. Try again.',
      };

      emit(ForgotPasswordFailure(message));
    } catch (_) {
      if (isClosed) return;

      emit(
        const ForgotPasswordFailure('Something went wrong. Please try again.'),
      );
    }
  }
}
