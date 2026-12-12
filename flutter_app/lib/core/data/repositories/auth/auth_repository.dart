import '../../datasources/remote/auth/auth_api_service.dart';

import '../../models/auth/login_request.dart';
import '../../models/auth/register_request.dart';
import '../../models/auth/token_response.dart';
import '../../models/auth/user_response.dart';
import '../../models/auth/refresh_token_request.dart';

import '../../models/auth/verification_request.dart';
import '../../models/auth/verification_response.dart';
import '../../models/auth/verify_email_request.dart';
import '../../models/auth/verify_email_response.dart';

import '../../models/auth/forgot_password_request.dart';
import '../../models/auth/reset_password_request.dart';
import '../../models/auth/change_password_request.dart';
import '../../models/auth/password_action_response.dart';

import '../../models/auth/account_confirmation_request.dart';
import '../../models/auth/account_action_response.dart';

class AuthRepository {
  AuthRepository(this._apiService);

  final AuthApiService _apiService;

  // Register
  Future<UserResponse> register({
    required String email,
    required String password,
  }) {
    return _apiService.register(
      RegisterRequest(email: email.trim(), password: password),
    );
  }

  // Login
  Future<TokenResponse> login({
    required String email,
    required String password,
  }) {
    return _apiService.login(
      LoginRequest(email: email.trim(), password: password),
    );
  }

  // Refresh Token
  Future<TokenResponse> refreshToken(String refreshToken) {
    return _apiService.refresh(RefreshTokenRequest(refreshToken: refreshToken));
  }

  // Current User
  Future<UserResponse> getCurrentUser() {
    return _apiService.getCurrentUser();
  }

  // Logout
  Future<void> logout(String refreshToken) {
    return _apiService.logout(RefreshTokenRequest(refreshToken: refreshToken));
  }

  // Request Email Verification
  Future<VerificationResponse> requestEmailVerification(String email) {
    return _apiService.requestEmailVerification(
      VerificationRequest(email: email.trim()),
    );
  }

  // Verify Email
  Future<VerifyEmailResponse> verifyEmail({
    required String email,
    required String otp,
  }) {
    return _apiService.verifyEmail(
      VerifyEmailRequest(email: email.trim(), otp: otp.trim()),
    );
  }

  // Forgot Password
  Future<PasswordActionResponse> forgotPassword(String email) {
    return _apiService.forgotPassword(
      ForgotPasswordRequest(email: email.trim()),
    );
  }

  // Reset Password
  Future<PasswordActionResponse> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) {
    return _apiService.resetPassword(
      ResetPasswordRequest(
        email: email.trim(),
        otp: otp.trim(),
        newPassword: newPassword,
      ),
    );
  }

  // Change Password
  Future<PasswordActionResponse> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _apiService.changePassword(
      ChangePasswordRequest(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    );
  }

  // Logout All Devices
  Future<AccountActionResponse> logoutAll() {
    return _apiService.logoutAll();
  }

  // Deactivate Account
  Future<AccountActionResponse> deactivateAccount(String password) {
    return _apiService.deactivateAccount(
      AccountConfirmationRequest(password: password),
    );
  }

  // Delete Account
  Future<AccountActionResponse> deleteAccount(String password) {
    return _apiService.deleteAccount(
      AccountConfirmationRequest(password: password),
    );
  }
}
