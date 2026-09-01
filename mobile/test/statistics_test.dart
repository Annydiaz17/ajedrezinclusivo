import 'dart:convert';

import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/statistics/models/game_statistics.dart';
import 'package:ajedrez_inclusivo/features/statistics/services/statistics_controller.dart';
import 'package:ajedrez_inclusivo/features/statistics/services/statistics_service.dart';
import 'package:ajedrez_inclusivo/features/statistics/statistics_messages.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _statsJson({
  int total = 4,
  int wins = 2,
  int losses = 1,
  int draws = 1,
  int abandoned = 0,
  int winRate = 50,
  int lossRate = 25,
  int drawRate = 25,
  int totalMoves = 40,
  double averageMoves = 10,
  int longest = 16,
  int shortest = 4,
}) {
  return {
    'totalGames': total,
    'wins': wins,
    'losses': losses,
    'draws': draws,
    'abandoned': abandoned,
    'winRate': winRate,
    'lossRate': lossRate,
    'drawRate': drawRate,
    'totalMoves': totalMoves,
    'averageMoves': averageMoves,
    'longestGameMoves': longest,
    'shortestGameMoves': shortest,
    'white': {
      'games': 3,
      'wins': 2,
      'losses': 1,
      'draws': 0,
      'winRate': 67,
    },
    'black': {
      'games': 1,
      'wins': 0,
      'losses': 0,
      'draws': 1,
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
  test('GameStatistics.fromJson', () {
    final stats = GameStatistics.fromJson(_statsJson());
    expect(stats.totalGames, 4);
    expect(stats.wins, 2);
    expect(stats.losses, 1);
    expect(stats.draws, 1);
    expect(stats.winRate, 50);
    expect(stats.averageMoves, 10);
    expect(stats.white.games, 3);
    expect(stats.white.winRate, 67);
    expect(stats.black.draws, 1);
    expect(stats.isEmpty, isFalse);
  });

  test('GameStatistics vacío', () {
    final stats = GameStatistics.fromJson(_statsJson(total: 0, wins: 0, losses: 0, draws: 0, winRate: 0, lossRate: 0, drawRate: 0, totalMoves: 0, averageMoves: 0, longest: 0, shortest: 0));
    expect(stats.isEmpty, isTrue);
    expect(GameStatistics.empty().winRate, 0);
  });

  test('StatisticsService parsea la respuesta', () async {
    final service = StatisticsService(
      ApiClient(
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/games/statistics');
          return _json({'statistics': _statsJson()});
        }),
        baseUrl: 'http://localhost:3001',
      )..authToken = 'token',
    );
    final stats = await service.getStatistics();
    expect(stats.wins, 2);
    expect(stats.longestGameMoves, 16);
  });

  test('StatisticsController carga estadísticas autenticado', () async {
    final api = ApiClient(
      client: MockClient((request) async {
        return _json({'statistics': _statsJson()});
      }),
      baseUrl: 'http://localhost:3001',
    )..authToken = 'token';
    final auth = AuthController(
      service: AuthService(client: api, tokenStore: MemoryTokenStore()),
      restoreOnStart: false,
      initialStatus: AuthStatus.authenticated,
    );
    addTearDown(auth.dispose);
    final controller = StatisticsController(
      service: StatisticsService(api),
      auth: auth,
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.state, StatisticsViewState.loaded);
    expect(controller.statistics?.wins, 2);
    expect(controller.isEmpty, isFalse);
  });

  test('StatisticsController estado vacío', () async {
    final api = ApiClient(
      client: MockClient((request) async {
        return _json({'statistics': _statsJson(total: 0, wins: 0, losses: 0, draws: 0, winRate: 0, lossRate: 0, drawRate: 0, totalMoves: 0, averageMoves: 0, longest: 0, shortest: 0)});
      }),
      baseUrl: 'http://localhost:3001',
    )..authToken = 'token';
    final auth = AuthController(
      service: AuthService(client: api, tokenStore: MemoryTokenStore()),
      restoreOnStart: false,
      initialStatus: AuthStatus.authenticated,
    );
    addTearDown(auth.dispose);
    final controller = StatisticsController(
      service: StatisticsService(api),
      auth: auth,
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.isEmpty, isTrue);
  });

  test('StatisticsController error de red', () async {
    final api = ApiClient(
      client: MockClient((request) async {
        throw Exception('socket');
      }),
      baseUrl: 'http://localhost:3001',
    )..authToken = 'token';
    final auth = AuthController(
      service: AuthService(client: api, tokenStore: MemoryTokenStore()),
      restoreOnStart: false,
      initialStatus: AuthStatus.authenticated,
    );
    addTearDown(auth.dispose);
    final controller = StatisticsController(
      service: StatisticsService(api),
      auth: auth,
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(controller.hasError, isTrue);
    expect(controller.errorMessage, StatisticsMessages.loadError);
  });

  test('StatisticsController invitado no llama a la API', () async {
    var called = false;
    final api = ApiClient(
      client: MockClient((request) async {
        called = true;
        return _json({'statistics': _statsJson()});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = AuthController(
      service: AuthService(client: api, tokenStore: MemoryTokenStore()),
      restoreOnStart: false,
      initialStatus: AuthStatus.guest,
    );
    addTearDown(auth.dispose);
    final controller = StatisticsController(
      service: StatisticsService(api),
      auth: auth,
    );
    addTearDown(controller.dispose);
    await controller.load();
    expect(called, isFalse);
    expect(controller.errorMessage, StatisticsMessages.requiresAccount);
  });
}
