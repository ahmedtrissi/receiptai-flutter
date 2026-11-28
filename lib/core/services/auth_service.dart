import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  static const _storage    = FlutterSecureStorage();
  static const _tokenKey   = 'auth_token';
  static const _emailKey   = 'saved_email';
  static const _rememberKey = 'remember_me';

  // ─── Token ────────────────────────────────────────────────────
  static Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  static Future<void> deleteToken() async {
    await _storage.delete(key: _tokenKey);
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // ─── Remember Me ──────────────────────────────────────────────
  static Future<void> saveRememberMe({
    required bool remember,
    required String email,
  }) async {
    await _storage.write(key: _rememberKey, value: remember.toString());
    if (remember) {
      await _storage.write(key: _emailKey, value: email);
    } else {
      await _storage.delete(key: _emailKey);
    }
  }

  static Future<String?> getSavedEmail() async {
    final remember = await _storage.read(key: _rememberKey);
    if (remember == 'true') {
      return await _storage.read(key: _emailKey);
    }
    return null;
  }

  static Future<bool> getRememberMe() async {
    final val = await _storage.read(key: _rememberKey);
    return val == 'true';
  }

  // ─── Full logout (clears everything) ──────────────────────────
  static Future<void> logout({bool keepEmail = false}) async {
    await deleteToken();
    if (!keepEmail) {
      // Only clear email if remember me was off
      final remember = await getRememberMe();
      if (!remember) {
        await _storage.delete(key: _emailKey);
      }
    }
  }
}