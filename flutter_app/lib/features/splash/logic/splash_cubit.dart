import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/storage/preferences_service.dart';
import '../../../core/routing/route_guards.dart';
import '../../../core/services/auth_session_service.dart';

import 'splash_state.dart';

class SplashCubit extends Cubit<SplashState> {
  SplashCubit(this._preferences, this._routeGuards, this._sessionService)
    : super(const SplashInitial());

  final PreferencesService _preferences;
  final RouteGuards _routeGuards;
  final AuthSessionService _sessionService;

  Future<void> initialize() async {
    if (state is SplashLoading || state is SplashCompleted) {
      return;
    }

    emit(const SplashLoading());

    try {
      final onboardingCompleted = _preferences.isOnboardingCompleted;

      _routeGuards.initialize(onboardingCompleted: onboardingCompleted);

      await Future<void>.delayed(const Duration(seconds: 3));

      if (isClosed) return;

      await _sessionService.restoreSession();

      if (isClosed) return;

      emit(const SplashCompleted());
    } catch (_) {
      if (isClosed) return;

      emit(const SplashFailure('Unable to initialize the application.'));
    }
  }
}
