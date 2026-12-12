import 'package:flutter/foundation.dart';

import 'app_routes.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class RouteGuards extends ChangeNotifier {
  AuthStatus _authStatus = AuthStatus.unknown;

  bool _onboardingCompleted = false;

  bool _initialSetupCompleted = false;

  AuthStatus get authStatus => _authStatus;

  bool get isAuthenticated => _authStatus == AuthStatus.authenticated;

  bool get isOnboardingCompleted => _onboardingCompleted;

  bool get isInitialSetupCompleted => _initialSetupCompleted;

  void initialize({required bool onboardingCompleted}) {
    _onboardingCompleted = onboardingCompleted;
    _initialSetupCompleted = false;
    _authStatus = AuthStatus.unknown;

    notifyListeners();
  }

  void updateAuthentication(AuthStatus status) {
    _authStatus = status;

    if (status == AuthStatus.unauthenticated) {
      _initialSetupCompleted = false;
    }

    notifyListeners();
  }

  void updateSession({
    required AuthStatus status,
    required bool initialSetupCompleted,
  }) {
    _authStatus = status;

    _initialSetupCompleted =
        status == AuthStatus.authenticated && initialSetupCompleted;

    notifyListeners();
  }

  void completeOnboarding() {
    _onboardingCompleted = true;
    notifyListeners();
  }

  void updateInitialSetup(bool completed) {
    _initialSetupCompleted = completed;
    notifyListeners();
  }

  static const Set<String> _authRoutes = {
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.forgotPassword,
    AppRoutes.otpVerification,
    AppRoutes.resetPassword,
  };

  static const Set<String> _setupRoutes = {
    AppRoutes.initialSetup,
    AppRoutes.capacitySetup,
    AppRoutes.notificationPermissions,
  };

  String? redirect(String location) {
    if (_authStatus == AuthStatus.unknown) {
      return location == AppRoutes.splash ? null : AppRoutes.splash;
    }

    if (!_onboardingCompleted) {
      return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
    }

    if (!isAuthenticated) {
      return _authRoutes.contains(location) ? null : AppRoutes.login;
    }

    if (!_initialSetupCompleted) {
      return _setupRoutes.contains(location) ? null : AppRoutes.initialSetup;
    }

    if (location == AppRoutes.splash ||
        location == AppRoutes.onboarding ||
        _authRoutes.contains(location) ||
        _setupRoutes.contains(location)) {
      return AppRoutes.dashboard;
    }

    return null;
  }
}
