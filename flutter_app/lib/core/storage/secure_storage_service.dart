import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/storage_keys.dart';

class SecureStorageService {
  SecureStorageService(this._storage);

  final FlutterSecureStorage _storage;

  Future<void> write(String key, String value) {
    return _storage.write(key: key, value: value);
  }

  Future<String?> read(String key) {
    return _storage.read(key: key);
  }

  Future<void> delete(String key) {
    return _storage.delete(key: key);
  }

  // Authentication Tokens

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    if (accessToken.isEmpty || refreshToken.isEmpty) {
      throw ArgumentError('Tokens cannot be empty.');
    }

    await write(
      StorageKeys.authTokens,
      jsonEncode({'access_token': accessToken, 'refresh_token': refreshToken}),
    );
  }

  Future<({String accessToken, String refreshToken})?> getTokens() async {
    final value = await read(StorageKeys.authTokens);

    if (value == null) {
      return null;
    }

    try {
      final data = jsonDecode(value);

      if (data is! Map<String, dynamic>) {
        return null;
      }

      final access = data['access_token'];
      final refresh = data['refresh_token'];

      if (access is! String ||
          refresh is! String ||
          access.isEmpty ||
          refresh.isEmpty) {
        return null;
      }

      return (accessToken: access, refreshToken: refresh);
    } on FormatException {
      return null;
    }
  }

  Future<String?> getAccessToken() async {
    return (await getTokens())?.accessToken;
  }

  Future<String?> getRefreshToken() async {
    return (await getTokens())?.refreshToken;
  }

  Future<bool> hasTokens() async {
    return await getTokens() != null;
  }

  // User & Session

  Future<void> saveUserId(String userId) {
    return write(StorageKeys.userId, userId);
  }

  Future<String?> getUserId() {
    return read(StorageKeys.userId);
  }

  Future<void> saveSessionId(String sessionId) {
    return write(StorageKeys.sessionId, sessionId);
  }

  Future<String?> getSessionId() {
    return read(StorageKeys.sessionId);
  }

  // Logout

  Future<void> clearAuthData() async {
    await delete(StorageKeys.authTokens);
    await delete(StorageKeys.accessToken);
    await delete(StorageKeys.refreshToken);
    await delete(StorageKeys.userId);
    await delete(StorageKeys.sessionId);
  }
}
