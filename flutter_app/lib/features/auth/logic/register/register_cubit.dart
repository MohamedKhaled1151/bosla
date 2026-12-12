import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/repositories/auth/auth_repository.dart';

import 'register_state.dart';

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit(this._repository) : super(const RegisterInitial());

  final AuthRepository _repository;

  Future<void> register({
    required String email,
    required String password,
  }) async {
    if (state is RegisterLoading || state is RegisterSuccess) {
      return;
    }

    emit(const RegisterLoading());

    try {
      final user = await _repository.register(
        email: email.trim(),
        password: password,
      );

      if (isClosed) return;

      emit(RegisterSuccess(user.email));
    } on DioException catch (error) {
      if (isClosed) return;

      emit(RegisterFailure(_handleError(error)));
    } catch (_) {
      if (isClosed) return;

      emit(const RegisterFailure('Unable to create your account. Try again.'));
    }
  }

  String _handleError(DioException error) {
    switch (error.response?.statusCode) {
      case 400:
        return 'Unable to create this account.';

      case 409:
        return 'An account with this email already exists.';

      case 422:
        return 'Please check your email and password.';

      case 429:
        return 'Too many attempts. Try again later.';
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timed out. Try again.';

      case DioExceptionType.connectionError:
        return 'Unable to connect to the server.';

      default:
        return 'Registration failed. Please try again.';
    }
  }
}
