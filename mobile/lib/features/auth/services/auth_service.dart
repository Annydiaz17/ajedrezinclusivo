import '../../../core/accessibility/accessibility_settings.dart';
import '../../../core/network/api_client.dart';
import '../models/auth_user.dart';
import 'token_store.dart';

class AuthSession {
  const AuthSession({required this.accessToken, required this.user});

  final String accessToken;
  final AuthUser user;
}

/// Autenticación contra Express. No conoce JWT_SECRET ni PostgreSQL.
class AuthService {
  AuthService({
    required this._client,
    required this._tokenStore,
  });

  final ApiClient _client;
  final TokenStore _tokenStore;

  ApiClient get client => _client;

  Future<AuthSession> register({
    required String email,
    required String password,
    required String displayName,
  }) {
    return _authenticate(
      '/api/auth/register',
      {
        'email': email.trim(),
        'password': password,
        'displayName': displayName.trim(),
      },
    );
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) {
    return _authenticate('/api/auth/login', {
      'email': email.trim(),
      'password': password,
    });
  }

  Future<AuthSession> _authenticate(
    String path,
    Map<String, dynamic> body,
  ) async {
    final json = await _client.postJson(path, body);
    final token = json['accessToken'] as String? ?? '';
    final userJson = json['user'];
    if (token.isEmpty || userJson is! Map<String, dynamic>) {
      throw ApiException('La respuesta de autenticación no es válida.');
    }
    final user = AuthUser.fromJson(userJson);
    _client.authToken = token;
    await _tokenStore.saveSession(accessToken: token, user: user);
    return AuthSession(accessToken: token, user: user);
  }

  Future<AuthUser> me() async {
    final json = await _client.getJson('/api/auth/me');
    return AuthUser.fromJson(json);
  }

  Future<AuthSession?> restoreSession() async {
    final token = await _tokenStore
        .readToken()
        .timeout(ApiClient.defaultTimeout, onTimeout: () => null);
    if (token == null || token.isEmpty) {
      return null;
    }
    _client.authToken = token;
    try {
      final user = await me();
      await _tokenStore.saveSession(accessToken: token, user: user);
      return AuthSession(accessToken: token, user: user);
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await logout();
        return null;
      }
      rethrow;
    }
  }

  Future<void> logout() async {
    _client.authToken = null;
    await _tokenStore.clear();
  }

  Future<AccessibilitySettings> getAccessibilitySettings() async {
    final json = await _client.getJson('/api/settings/accessibility');
    return AccessibilitySettings.fromApi(json);
  }

  Future<AccessibilitySettings> updateAccessibilitySettings(
    AccessibilitySettings settings,
  ) async {
    final json = await _client.putJson(
      '/api/settings/accessibility',
      settings.toApi(),
    );
    return AccessibilitySettings.fromApi(json);
  }
}
