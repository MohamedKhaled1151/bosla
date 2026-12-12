import 'package:dio/dio.dart';

import '../data/datasources/remote/auth/auth_api_service.dart';
import '../data/models/auth/login_request.dart';
import '../data/models/auth/refresh_token_request.dart';
import '../data/models/auth/token_response.dart';
import '../data/models/user/profile_response.dart';

import '../networking/api_constants.dart';
import '../routing/route_guards.dart';
import '../storage/secure_storage_service.dart';

class AuthSessionService {
  AuthSessionService({
    required Dio publicDio,
    required SecureStorageService storage,
    required RouteGuards routeGuards,
  }) : _publicDio = publicDio,
       // ignore: prefer_initializing_formals
       _storage = storage,
       // ignore: prefer_initializing_formals
       _routeGuards = routeGuards,
       _publicAuthApi = AuthApiService(publicDio);

  final Dio _publicDio;
  final SecureStorageService _storage;
  final RouteGuards _routeGuards;
  final AuthApiService _publicAuthApi;

  Future<TokenResponse?>? _refreshFuture;

  Future<void> _saveTokens(TokenResponse tokens) {
    return _storage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
  }

  Future<ProfileResponse> _getProfile(String accessToken) async {
    final response = await _publicDio.get<Map<String, dynamic>>(
      ApiConstants.userProfile,
      options: Options(
        headers: {
          ApiConstants.authorization: '${ApiConstants.bearer} $accessToken',
        },
      ),
    );

    final data = response.data;

    if (data == null) {
      throw const FormatException('Empty profile response.');
    }

    return ProfileResponse.fromJson(data);
  }

  Future<void> _activateSession(ProfileResponse profile) async {
    await _storage.saveUserId(profile.userId);

    _routeGuards.updateSession(
      status: AuthStatus.authenticated,
      initialSetupCompleted: profile.onboardingCompleted,
    );
  }

  // Login

  Future<ProfileResponse> login({
    required String email,
    required String password,
  }) async {
    final tokens = await _publicAuthApi.login(
      LoginRequest(email: email.trim(), password: password),
    );

    final profile = await _getProfile(tokens.accessToken);

    await _saveTokens(tokens);

    await _activateSession(profile);

    return profile;
  }

  // Restore Session

  Future<void> restoreSession() async {
    final tokens = await _storage.getTokens();

    if (tokens == null) {
      await clearSession();
      return;
    }

    try {
      final profile = await _getProfile(tokens.accessToken);

      await _activateSession(profile);
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) {
        rethrow;
      }

      final refreshed = await refreshSession();

      if (refreshed == null) {
        return;
      }

      final profile = await _getProfile(refreshed.accessToken);

      await _activateSession(profile);
    }
  }

  // Refresh Session

  Future<TokenResponse?> refreshSession() {
    final existing = _refreshFuture;

    if (existing != null) {
      return existing;
    }

    final future = _performRefresh().whenComplete(() => _refreshFuture = null);

    _refreshFuture = future;

    return future;
  }

  Future<TokenResponse?> _performRefresh() async {
    final refreshToken = await _storage.getRefreshToken();

    if (refreshToken == null) {
      await clearSession();
      return null;
    }

    try {
      final tokens = await _publicAuthApi.refresh(
        RefreshTokenRequest(refreshToken: refreshToken),
      );

      // Do not restore a session that was cleared
      // or replaced while refresh was in progress.
      final currentRefreshToken = await _storage.getRefreshToken();

      if (currentRefreshToken != refreshToken) {
        return null;
      }

      await _saveTokens(tokens);

      return tokens;
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;

      if (statusCode == 401 || statusCode == 403) {
        if (await _storage.getRefreshToken() == refreshToken) {
          await clearSession();
        }

        return null;
      }

      rethrow;
    }
  }

  // Logout

  Future<void> logout() async {
    final pendingRefresh = _refreshFuture;

    if (pendingRefresh != null) {
      try {
        await pendingRefresh;
      } catch (_) {
        // Continue logout even if refresh fails.
      }
    }

    final refreshToken = await _storage.getRefreshToken();

    try {
      if (refreshToken != null) {
        await _publicAuthApi.logout(
          RefreshTokenRequest(refreshToken: refreshToken),
        );
      }
    } finally {
      await clearSession();
    }
  }

  // Clear Session

  Future<void> clearSession() async {
    await _storage.clearAuthData();

    _routeGuards.updateSession(
      status: AuthStatus.unauthenticated,
      initialSetupCompleted: false,
    );
  }
}
