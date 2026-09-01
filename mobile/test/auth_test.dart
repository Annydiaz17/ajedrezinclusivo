import 'dart:async';
import 'dart:convert';

import 'package:ajedrez_inclusivo/app.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_controller.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_settings.dart';
import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/features/auth/models/auth_user.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/chess/chess_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  AuthController controllerWith(MockClient client, {AuthStatus status = AuthStatus.unauthenticated}) {
    final api = ApiClient(client: client, baseUrl: 'http://localhost:3001');
    final store = MemoryTokenStore();
    final auth = AuthController(
      service: AuthService(client: api, tokenStore: store),
      restoreOnStart: false,
      initialStatus: status,
    );
    api.onUnauthorized = auth.handleUnauthorized;
    addTearDown(auth.dispose);
    return auth;
  }

  test('login correcto guarda sesión', () async {
    final store = MemoryTokenStore();
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/auth/login');
        return http.Response(
          jsonEncode({
            'accessToken': 'token-ok',
            'user': {
              'id': 'u1',
              'email': 'ana@example.com',
              'displayName': 'Ana',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      baseUrl: 'http://localhost:3001',
    );
    final service = AuthService(client: api, tokenStore: store);
    final session = await service.login(
      email: 'ana@example.com',
      password: 'secreto12',
    );
    expect(session.accessToken, 'token-ok');
    expect(store.token, 'token-ok');
    expect(store.user?.displayName, 'Ana');
  });

  test('login incorrecto lanza ApiException', () async {
    final api = ApiClient(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'Correo o contraseña incorrectos.'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      }),
      baseUrl: 'http://localhost:3001',
    );
    final service = AuthService(
      client: api,
      tokenStore: MemoryTokenStore(),
    );
    expect(
      () => service.login(email: 'ana@example.com', password: 'mala'),
      throwsA(isA<ApiException>()),
    );
  });

  test('registro envía nombre correo y contraseña', () async {
    final api = ApiClient(
      client: MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['displayName'], 'Ana');
        expect(body['email'], 'ana@example.com');
        return http.Response(
          jsonEncode({
            'accessToken': 'token-reg',
            'user': {
              'id': 'u2',
              'email': 'ana@example.com',
              'displayName': 'Ana',
            },
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
      baseUrl: 'http://localhost:3001',
    );
    final service = AuthService(
      client: api,
      tokenStore: MemoryTokenStore(),
    );
    final session = await service.register(
      email: 'ana@example.com',
      password: 'secreto12',
      displayName: 'Ana',
    );
    expect(session.user.displayName, 'Ana');
  });

  test('logout borra el token', () async {
    final store = MemoryTokenStore();
    await store.saveSession(
      accessToken: 'abc',
      user: const AuthUser(id: '1', email: 'a@b.c', displayName: 'A'),
    );
    final service = AuthService(
      client: ApiClient(
        client: MockClient((request) async => http.Response('{}', 200)),
        baseUrl: 'http://localhost:3001',
      ),
      tokenStore: store,
    );
    await service.logout();
    expect(store.token, isNull);
  });

  test('sesión persistida se restaura con /me', () async {
    final store = MemoryTokenStore();
    await store.saveSession(
      accessToken: 'saved',
      user: const AuthUser(id: '1', email: 'a@b.c', displayName: 'A'),
    );
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/auth/me');
        expect(request.headers['authorization'], 'Bearer saved');
        return http.Response(
          jsonEncode({
            'id': '1',
            'email': 'a@b.c',
            'displayName': 'A',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      baseUrl: 'http://localhost:3001',
    );
    final service = AuthService(client: api, tokenStore: store);
    final session = await service.restoreSession();
    expect(session?.user.email, 'a@b.c');
  });

  test('sesión expirada limpia el token', () async {
    final store = MemoryTokenStore();
    await store.saveSession(accessToken: 'old', user: null);
    final api = ApiClient(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'La sesión ha caducado.'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      }),
      baseUrl: 'http://localhost:3001',
    );
    final service = AuthService(client: api, tokenStore: store);
    final session = await service.restoreSession();
    expect(session, isNull);
    expect(store.token, isNull);
  });

  test('restaurar sesión no se queda colgado si el servidor no responde', () async {
    final store = MemoryTokenStore();
    await store.saveSession(
      accessToken: 'saved',
      user: const AuthUser(id: '1', email: 'a@b.c', displayName: 'A'),
    );
    final api = ApiClient(
      client: MockClient((request) async {
        await Future<void>.delayed(const Duration(seconds: 30));
        return http.Response('{}', 200);
      }),
      baseUrl: 'http://10.0.2.2:3001',
      requestTimeout: const Duration(milliseconds: 50),
    );
    final auth = AuthController(
      service: AuthService(client: api, tokenStore: store),
    );
    addTearDown(auth.dispose);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(auth.status, AuthStatus.unauthenticated);
    expect(auth.isAuthenticated, isFalse);
  });

  testWidgets('modo invitado muestra el inicio', (tester) async {
    final auth = guestAuthController();
    addTearDown(auth.dispose);
    await tester.pumpWidget(AjedrezInclusivoApp(authController: auth));
    await tester.pump();
    expect(find.text('Nueva partida'), findsOneWidget);
    expect(find.text('Continuar como invitado'), findsNothing);
    expect(find.textContaining('invitado'), findsWidgets);
  });

  testWidgets('sin sesión se puede continuar como invitado', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final auth = controllerWith(
      MockClient((request) async => http.Response('{}', 404)),
    );
    await tester.pumpWidget(AjedrezInclusivoApp(authController: auth));
    await tester.pump();
    expect(find.text('Continuar como invitado'), findsOneWidget);
    final guest = find.text('Continuar como invitado');
    await tester.ensureVisible(guest);
    await tester.tap(guest);
    await tester.pump();
    expect(auth.isGuest, isTrue);
    expect(find.text('Nueva partida'), findsOneWidget);
  });

  testWidgets('configuración remota se aplica al autenticar', (tester) async {
    final a11y = AccessibilityController();
    addTearDown(a11y.dispose);
    var settingsCalls = 0;
    final auth = controllerWith(
      MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return http.Response(
            jsonEncode({
              'accessToken': 'tok',
              'user': {
                'id': 'u1',
                'email': 'ana@example.com',
                'displayName': 'Ana',
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == '/api/settings/accessibility') {
          settingsCalls += 1;
          return http.Response(
            jsonEncode({
              'textScale': 1.45,
              'highContrast': true,
              'voiceEnabled': false,
              'voiceSpeed': 0.5,
              'confirmMoves': true,
              'voiceVolume': 80,
              'voicePitch': 1.0,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{}', 404);
      }),
    );

    await tester.pumpWidget(
      AjedrezInclusivoApp(controller: a11y, authController: auth),
    );
    await tester.pump();

    await auth.login(email: 'ana@example.com', password: 'secreto12');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(auth.isAuthenticated, isTrue);
    expect(settingsCalls, 1);
    expect(a11y.settings.highContrast, isTrue);
    expect(a11y.settings.textScale.factor, 1.45);
  });

  test('error de red se convierte en mensaje', () async {
    final auth = AuthController(
      service: AuthService(
        client: ApiClient(
          client: MockClient((request) async {
            throw TimeoutException('falló');
          }),
          baseUrl: 'http://localhost:3001',
        ),
        tokenStore: MemoryTokenStore(),
      ),
      restoreOnStart: false,
      initialStatus: AuthStatus.unauthenticated,
    );
    addTearDown(auth.dispose);
    final ok = await auth.login(email: 'a@b.c', password: 'secreto12');
    expect(ok, isFalse);
    expect(auth.errorMessage, isNotNull);
  });

  testWidgets('el tablero es accesible sin autenticación', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final auth = guestAuthController();
    addTearDown(auth.dispose);

    await tester.pumpWidget(AjedrezInclusivoApp(authController: auth));
    await tester.pump();
    expect(auth.isGuest, isTrue);

    await tester.tap(find.text('Nueva partida'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Comenzar partida'));
    await tester.tap(find.text('Comenzar partida'));
    await tester.pumpAndSettle();

    expect(find.byType(ChessBoard), findsOneWidget);
    expect(find.text('Preguntar al entrenador'), findsOneWidget);
  });
}
