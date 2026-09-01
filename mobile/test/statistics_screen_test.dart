import 'dart:convert';

import 'package:ajedrez_inclusivo/app.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_controller.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_settings.dart';
import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/core/theme/app_theme.dart';
import 'package:ajedrez_inclusivo/core/theme/app_tokens.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_controller.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_service.dart';
import 'package:ajedrez_inclusivo/features/statistics/services/statistics_controller.dart';
import 'package:ajedrez_inclusivo/features/statistics/services/statistics_service.dart';
import 'package:ajedrez_inclusivo/features/statistics/statistics_messages.dart';
import 'package:ajedrez_inclusivo/features/statistics/statistics_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _statsJson({
  int total = 3,
  int wins = 2,
  int losses = 1,
  int draws = 0,
  int abandoned = 1,
  int winRate = 67,
}) {
  return {
    'totalGames': total,
    'wins': wins,
    'losses': losses,
    'draws': draws,
    'abandoned': abandoned,
    'winRate': winRate,
    'lossRate': 33,
    'drawRate': 0,
    'totalMoves': 24,
    'averageMoves': 8,
    'longestGameMoves': 12,
    'shortestGameMoves': 4,
    'white': {
      'games': 2,
      'wins': 2,
      'losses': 0,
      'draws': 0,
      'winRate': 100,
    },
    'black': {
      'games': 1,
      'wins': 0,
      'losses': 1,
      'draws': 0,
      'winRate': 0,
    },
  };
}

http.Response _json(Object body, [int status = 200]) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  AuthController authFor(
    ApiClient api, {
    AuthStatus status = AuthStatus.authenticated,
  }) {
    if (status == AuthStatus.authenticated) {
      api.authToken = 'token';
    }
    final auth = AuthController(
      service: AuthService(client: api, tokenStore: MemoryTokenStore()),
      restoreOnStart: false,
      initialStatus: status,
    );
    addTearDown(auth.dispose);
    return auth;
  }

  Future<void> pumpStats(
    WidgetTester tester, {
    required ApiClient api,
    required AuthController auth,
    AccessibilityController? a11y,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final accessibility = a11y ?? AccessibilityController();
    if (a11y == null) addTearDown(accessibility.dispose);
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);
    final statistics = StatisticsController(
      service: StatisticsService(api),
      auth: auth,
    );
    addTearDown(statistics.dispose);
    await tester.pumpWidget(
      AjedrezInclusivoApp(
        controller: accessibility,
        authController: auth,
        learningController: learning,
        statisticsController: statistics,
      ),
    );
    await tester.pump();
  }

  testWidgets('invitado no ve el acceso a estadísticas', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async => _json({'lessons': <Object>[]})),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api, status: AuthStatus.guest);
    await pumpStats(tester, api: api, auth: auth);
    expect(find.text('Mis estadísticas'), findsNothing);
    expect(find.text('Nueva partida'), findsOneWidget);
  });

  testWidgets('autenticado abre estadísticas y ve el resumen', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/games/statistics') {
          return _json({'statistics': _statsJson()});
        }
        return _json({'lessons': <Object>[]});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpStats(tester, api: api, auth: auth);
    expect(find.text('Mis estadísticas'), findsOneWidget);
    await tester.tap(find.text('Mis estadísticas'));
    await tester.pumpAndSettle();
    expect(find.text(StatisticsMessages.title), findsWidgets);
    expect(find.text('Partidas: 3'), findsWidgets);
    expect(find.text('Victorias: 2'), findsWidgets);
    expect(find.text('Derrotas: 1'), findsWidgets);
    expect(find.text('Tasa de victoria: 67%'), findsWidgets);
    expect(find.text('Blancas'), findsWidgets);
    expect(find.text('Negras'), findsWidgets);
    expect(find.text('Total: 24'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Total de partidas: 3')),
      findsNothing,
    );
    expect(
      find.bySemanticsLabel(RegExp('Partidas: 3')),
      findsWidgets,
    );
    expect(
      find.bySemanticsLabel(RegExp('Tasa de victoria: 67 por ciento')),
      findsWidgets,
    );
  });

  testWidgets('estado vacío invita a jugar', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/games/statistics') {
          return _json({
            'statistics': _statsJson(
              total: 0,
              wins: 0,
              losses: 0,
              draws: 0,
              abandoned: 0,
              winRate: 0,
            ),
          });
        }
        return _json({'lessons': <Object>[]});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpStats(tester, api: api, auth: auth);
    await tester.tap(find.text('Mis estadísticas'));
    await tester.pumpAndSettle();
    expect(find.text(StatisticsMessages.emptyTitle), findsOneWidget);
    expect(find.text(StatisticsMessages.emptyBody), findsOneWidget);
    expect(find.text(StatisticsMessages.play), findsOneWidget);
    await tester.tap(find.text(StatisticsMessages.play));
    await tester.pumpAndSettle();
    expect(find.text('Preparar nueva partida'), findsOneWidget);
  });

  testWidgets('error y reintentar', (tester) async {
    var fail = true;
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/games/statistics') {
          if (fail) {
            fail = false;
            throw Exception('socket');
          }
          return _json({'statistics': _statsJson()});
        }
        return _json({'lessons': <Object>[]});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpStats(tester, api: api, auth: auth);
    await tester.tap(find.text('Mis estadísticas'));
    await tester.pumpAndSettle();
    expect(find.text(StatisticsMessages.loadError), findsOneWidget);
    expect(find.text(StatisticsMessages.retry), findsOneWidget);
    await tester.tap(find.text(StatisticsMessages.retry));
    await tester.pumpAndSettle();
    expect(find.text('Victorias: 2'), findsWidgets);
  });

  testWidgets('loading accesible', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/games/statistics') {
          await Future<void>.delayed(const Duration(milliseconds: 40));
          return _json({'statistics': _statsJson()});
        }
        return _json({'lessons': <Object>[]});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpStats(tester, api: api, auth: auth);
    await tester.tap(find.text('Mis estadísticas'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));
    expect(find.text(StatisticsMessages.loading), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Partidas: 3'), findsWidgets);
  });

  testWidgets('alto contraste y texto grande', (tester) async {
    final a11y = AccessibilityController(
      const AccessibilitySettings(
        contrast: ContrastMode.high,
        textScale: TextScaleOption.veryLarge,
      ),
    );
    addTearDown(a11y.dispose);
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/games/statistics') {
          return _json({'statistics': _statsJson()});
        }
        return _json({'lessons': <Object>[]});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpStats(tester, api: api, auth: auth, a11y: a11y);
    await tester.tap(find.text('Mis estadísticas'));
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(StatisticsScreen));
    expect(context.palette, AppPalette.highContrast);
    expect(MediaQuery.of(context).textScaler.scale(10), closeTo(14.5, 0.01));
    expect(find.text(StatisticsMessages.title), findsWidgets);
  });
}
