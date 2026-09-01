import '../models/auth_user.dart';

abstract class TokenStore {
  Future<void> saveSession({required String accessToken, AuthUser? user});
  Future<String?> readToken();
  Future<AuthUser?> readUser();
  Future<void> clear();
}
