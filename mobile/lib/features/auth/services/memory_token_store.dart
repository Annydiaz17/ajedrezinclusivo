import '../models/auth_user.dart';
import 'token_store.dart';

class MemoryTokenStore implements TokenStore {
  String? token;
  AuthUser? user;

  @override
  Future<void> saveSession({required String accessToken, AuthUser? user}) async {
    token = accessToken;
    this.user = user;
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<AuthUser?> readUser() async => user;

  @override
  Future<void> clear() async {
    token = null;
    user = null;
  }
}
