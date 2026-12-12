import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

import '../../../../networking/api_constants.dart';

import '../../../models/auth/login_request.dart';
import '../../../models/auth/register_request.dart';
import '../../../models/auth/token_response.dart';
import '../../../models/auth/user_response.dart';
import '../../../models/auth/refresh_token_request.dart';

import '../../../models/auth/verification_request.dart';
import '../../../models/auth/verification_response.dart';
import '../../../models/auth/verify_email_request.dart';
import '../../../models/auth/verify_email_response.dart';

import '../../../models/auth/forgot_password_request.dart';
import '../../../models/auth/reset_password_request.dart';
import '../../../models/auth/change_password_request.dart';
import '../../../models/auth/password_action_response.dart';

import '../../../models/auth/account_confirmation_request.dart';
import '../../../models/auth/account_action_response.dart';

part 'auth_api_service.g.dart';

@RestApi()
abstract class AuthApiService {
  factory AuthApiService(Dio dio, {String? baseUrl}) = _AuthApiService;

  // Register

  @POST(ApiConstants.register)
  @Extra({ApiConstants.requiresAuth: false})
  Future<UserResponse> register(@Body() RegisterRequest request);

  // Login

  @POST(ApiConstants.login)
  @Extra({ApiConstants.requiresAuth: false})
  Future<TokenResponse> login(@Body() LoginRequest request);

  // Refresh

  @POST(ApiConstants.refresh)
  @Extra({
    ApiConstants.requiresAuth: false,
    ApiConstants.skipTokenRefresh: true,
  })
  Future<TokenResponse> refresh(@Body() RefreshTokenRequest request);

  // Current User

  @GET(ApiConstants.currentUser)
  Future<UserResponse> getCurrentUser();

  // Logout

  @POST(ApiConstants.logout)
  @Extra({
    ApiConstants.requiresAuth: false,
    ApiConstants.skipTokenRefresh: true,
  })
  Future<void> logout(@Body() RefreshTokenRequest request);

  // Request Email Verification

  @POST(ApiConstants.requestEmailVerification)
  @Extra({ApiConstants.requiresAuth: false})
  Future<VerificationResponse> requestEmailVerification(
    @Body() VerificationRequest request,
  );

  // Verify Email

  @POST(ApiConstants.verifyEmail)
  @Extra({ApiConstants.requiresAuth: false})
  Future<VerifyEmailResponse> verifyEmail(@Body() VerifyEmailRequest request);

  // Forgot Password

  @POST(ApiConstants.forgotPassword)
  @Extra({ApiConstants.requiresAuth: false})
  Future<PasswordActionResponse> forgotPassword(
    @Body() ForgotPasswordRequest request,
  );

  // Reset Password

  @POST(ApiConstants.resetPassword)
  @Extra({ApiConstants.requiresAuth: false})
  Future<PasswordActionResponse> resetPassword(
    @Body() ResetPasswordRequest request,
  );

  // Change Password

  @POST(ApiConstants.changePassword)
  Future<PasswordActionResponse> changePassword(
    @Body() ChangePasswordRequest request,
  );

  // Logout All Devices

  @POST(ApiConstants.logoutAll)
  Future<AccountActionResponse> logoutAll();

  // Deactivate Account

  @POST(ApiConstants.deactivateAccount)
  Future<AccountActionResponse> deactivateAccount(
    @Body() AccountConfirmationRequest request,
  );

  // Delete Account

  @POST(ApiConstants.deleteAccount)
  Future<AccountActionResponse> deleteAccount(
    @Body() AccountConfirmationRequest request,
  );
}
