import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/auth_session_service.dart';

import 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._sessionService) : super(const LoginInitial());

  final AuthSessionService _sessionService;

  Future<void> login({required String email, required String password}) async {
    if (state is LoginLoading || state is LoginSuccess) {
      return;
    }

    emit(const LoginLoading());

    try {
      await _sessionService.login(email: email.trim(), password: password);

      if (isClosed) return;

      emit(const LoginSuccess());
    } on DioException catch (error) {
      if (isClosed) return;

      final statusCode = error.response?.statusCode;
      final response = error.response?.data;

      String? errorCode;
      String? errorMessage;

      if (response is Map) {
        final apiError = response['error'];

        if (apiError is Map) {
          errorCode = apiError['code']?.toString();
          errorMessage = apiError['message']?.toString();
        }
      }

      // Account requires email verification

      if (statusCode == 403 &&
          (errorCode == 'EMAIL_NOT_VERIFIED' ||
              errorMessage == 'Please verify your email before signing in')) {
        emit(LoginEmailNotVerified(email.trim()));

        return;
      }

      emit(LoginFailure(_handleError(error)));
    } catch (_) {
      if (isClosed) return;

      emit(const LoginFailure('Something went wrong. Please try again.'));
    }
  }

  String _handleError(DioException error) {
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'Unable to connect to the server.';
    }

    switch (error.response?.statusCode) {
      case 400:
        return 'Invalid request.';

      case 401:
        return 'Invalid email or password.';

      case 403:
        return 'Your account is currently unavailable.';

      case 422:
        return 'Please check your email and password.';

      case 429:
        return 'Too many attempts. Try again later.';

      case 500:
        return 'Server error. Please try again later.';

      default:
        return 'Unable to sign in. Please try again.';
    }
  }
}
