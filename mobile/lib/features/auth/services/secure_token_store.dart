import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/auth_user.dart';
import 'token_store.dart';

class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'accessToken';
  static const _userKey = 'authUser';

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveSession({
    required String accessToken,
    AuthUser? user,
  }) async {
    await _storage.write(key: _tokenKey, value: accessToken);
    if (user != null) {
      await _storage.write(key: _userKey, value: jsonEncode(user.toJson()));
    }
  }

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<AuthUser?> readUser() async {
    final raw = await _storage.read(key: _userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is Map<String, dynamic>) {
        return AuthUser.fromJson(json);
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }
}
