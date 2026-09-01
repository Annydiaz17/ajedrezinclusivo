import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../models/auth_user.dart';
import 'auth_service.dart';

enum AuthStatus { loading, unauthenticated, guest, authenticated }

class AuthController extends ChangeNotifier {
  AuthController({
    required this._service,
    this.restoreOnStart = true,
    AuthStatus initialStatus = AuthStatus.loading,
  }) : _status = initialStatus {
    if (restoreOnStart) {
      // ignore: discarded_futures
      restoreSession();
    }
  }

  final AuthService _service;
  final bool restoreOnStart;

  AuthStatus _status;
  AuthUser? _user;
  String? _errorMessage;
  bool _busy = false;
  bool _handlingUnauthorized = false;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isBusy => _busy;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isGuest => _status == AuthStatus.guest;
  bool get canPlay =>
      _status == AuthStatus.guest || _status == AuthStatus.authenticated;

  Future<void> restoreSession() async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final session = await _service
          .restoreSession()
          .timeout(ApiClient.defaultTimeout);
      if (session == null) {
        _status = AuthStatus.unauthenticated;
        _user = null;
      } else {
        _status = AuthStatus.authenticated;
        _user = session.user;
      }
    } catch (_) {
      _status = AuthStatus.unauthenticated;
      _user = null;
    }
    notifyListeners();
  }

  void continueAsGuest() {
    _status = AuthStatus.guest;
    _user = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    return _run(() => _service.login(email: email, password: password));
  }

  Future<bool> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    return _run(
      () => _service.register(
        email: email,
        password: password,
        displayName: displayName,
      ),
    );
  }

  Future<bool> _run(Future<AuthSession> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final session = await action();
      _user = session.user;
      _status = AuthStatus.authenticated;
      return true;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo conectar con el servidor.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _service.logout();
    _user = null;
    _errorMessage = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void handleUnauthorized() {
    if (_handlingUnauthorized ||
        (_status != AuthStatus.authenticated &&
            _status != AuthStatus.loading)) {
      return;
    }
    _handlingUnauthorized = true;
    _user = null;
    _errorMessage = 'La sesión ha caducado. Vuelve a iniciar sesión.';
    _status = AuthStatus.unauthenticated;
    notifyListeners();
    // ignore: discarded_futures
    _service.logout().whenComplete(() {
      _handlingUnauthorized = false;
    });
  }

  AuthService get service => _service;
}
