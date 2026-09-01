import 'dart:convert';

import 'package:ajedrez_inclusivo/core/accessibility/accessibility_controller.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_scope.dart';
import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/features/auth/auth_scope.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/chess/services/chess_game_controller.dart';
import 'package:ajedrez_inclusivo/features/chess/services/fake_stockfish_engine.dart';
import 'package:ajedrez_inclusivo/features/chess/services/stockfish_service.dart';
import 'package:ajedrez_inclusivo/features/game/game_screen.dart';
import 'package:ajedrez_inclusivo/features/games/game_detail_screen.dart';
import 'package:ajedrez_inclusivo/features/games/game_scope.dart';
import 'package:ajedrez_inclusivo/features/games/games_list_screen.dart';
import 'package:ajedrez_inclusivo/features/games/models/game.dart';
import 'package:ajedrez_inclusivo/features/games/models/game_move.dart';
import 'package:ajedrez_inclusivo/features/games/models/move_sync.dart';
import 'package:ajedrez_inclusivo/features/games/services/game_controller.dart';
import 'package:ajedrez_inclusivo/features/games/services/game_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_output_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_service.dart';
import 'package:ajedrez_inclusivo/models/chess_piece.dart';
import 'package:ajedrez_inclusivo/models/game_play_state.dart';
import 'package:ajedrez_inclusivo/models/game_setup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _iso = '2026-08-18T12:00:00.000Z';
const _afterE4 =
    'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1';

Map<String, dynamic> _gameJson({
  String id = 'g1',
  String status = 'ACTIVE',
  String? result,
  String currentFen = startingFen,
  String? finalFen,
  int moveCount = 0,
  List<Map<String, dynamic>>? moves,
}) {
  return {
    'id': id,
    'status': status,
    'playerColor': 'WHITE',
    'difficulty': 'BEGINNER',
    'result': result,
    'initialFen': startingFen,
    'currentFen': currentFen,
    'finalFen': finalFen,
    'moveCount': moveCount,
    'createdAt': _iso,
    'updatedAt': _iso,
    'startedAt': _iso,
    'finishedAt': status == 'ACTIVE' ? null : _iso,
    'moves': ?moves,
  };
}

Map<String, dynamic> _moveJson({
  String id = 'm1',
  int ply = 1,
  String san = 'e4',
  String uci = 'e2e4',
  String fenAfter = _afterE4,
}) {
  return {
    'id': id,
    'gameId': 'g1',
    'ply': ply,
    'moveNumber': (ply + 1) ~/ 2,
    'color': ply.isOdd ? 'WHITE' : 'BLACK',
    'from': uci.substring(0, 2),
    'to': uci.substring(2, 4),
    'san': san,
    'uci': uci,
    'fenAfter': fenAfter,
    'capturedPiece': null,
    'promotion': null,
    'isCheck': false,
    'isCheckmate': false,
    'createdAt': _iso,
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

  group('fromJson', () {
    test('Game.fromJson', () {
      final game = Game.fromJson(_gameJson(
        currentFen: _afterE4,
        moveCount: 1,
        moves: [_moveJson()],
      ));
      expect(game.id, 'g1');
      expect(game.status, GameStatus.active);
      expect(game.playerColor, PieceColor.white);
      expect(game.difficulty, DifficultyLevel.beginner);
      expect(game.result, isNull);
      expect(game.initialFen, startingFen);
      expect(game.currentFen, _afterE4);
      expect(game.finalFen, isNull);
      expect(game.moveCount, 1);
      expect(game.moves, hasLength(1));
      expect(game.outcomeLabel, 'Sin resultado');
    });

    test('resultado relativo al color del jugador', () {
      expect(
        Game.fromJson(_gameJson(status: 'FINISHED', result: 'WHITE_WIN'))
            .outcomeLabel,
        'Victoria',
      );
      expect(
        Game.fromJson(_gameJson(status: 'FINISHED', result: 'BLACK_WIN'))
            .outcomeLabel,
        'Derrota',
      );
      expect(
        Game.fromJson(_gameJson(status: 'FINISHED', result: 'DRAW')).outcomeLabel,
        'Tablas',
      );
      expect(
        Game.fromJson({
          ..._gameJson(status: 'FINISHED', result: 'BLACK_WIN'),
          'playerColor': 'BLACK',
        }).outcomeLabel,
        'Victoria',
      );
      expect(Game.fromJson(_gameJson(status: 'ACTIVE')).canContinue, isTrue);
      expect(
        Game.fromJson(_gameJson(status: 'FINISHED', result: 'DRAW')).canContinue,
        isFalse,
      );
      expect(
        Game.fromJson(_gameJson(status: 'ABANDONED')).canContinue,
        isFalse,
      );
    });

    test('Move.fromJson', () {
      final move = GameMove.fromJson(_moveJson());
      expect(move.id, 'm1');
      expect(move.gameId, 'g1');
      expect(move.ply, 1);
      expect(move.moveNumber, 1);
      expect(move.color, 'WHITE');
      expect(move.from, 'e2');
      expect(move.to, 'e4');
      expect(move.san, 'e4');
      expect(move.uci, 'e2e4');
      expect(move.fenAfter, _afterE4);
    });
  });

  group('GameService y GameController', () {
    test('crear partida autenticado no envía userId', () async {
      Map<String, dynamic>? body;
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, '/api/games');
          expect(request.headers['authorization'], 'Bearer tok');
          body = jsonDecode(request.body) as Map<String, dynamic>;
          return _json({'game': _gameJson()}, 201);
        }),
        baseUrl: 'http://localhost:3001',
      );
      api.authToken = 'tok';
      final created = await GameService(api).createGame(
        playerColor: PieceColor.white,
        difficulty: DifficultyLevel.beginner,
        initialFen: startingFen,
      );
      expect(created.id, 'g1');
      expect(body!.containsKey('userId'), isFalse);
      expect(body!['playerColor'], 'WHITE');
      expect(body!['difficulty'], 'BEGINNER');
    });

    test('guardar movimiento', () async {
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, '/api/games/g1/moves');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['ply'], 1);
          expect(body['uci'], 'e2e4');
          return _json({
            'game': _gameJson(currentFen: _afterE4, moveCount: 1),
          }, 201);
        }),
        baseUrl: 'http://localhost:3001',
      );
      api.authToken = 'tok';
      final game = await GameService(api).saveMove(
        'g1',
        SaveMoveInput.fromLastMove(
          move: const LastMoveInfo(
            piece: PieceType.pawn,
            color: PieceColor.white,
            from: 'e2',
            to: 'e4',
            fromComputer: false,
            san: 'e4',
          ),
          ply: 1,
          fenAfter: _afterE4,
          status: GamePlayStatus.inProgress,
        ),
      );
      expect(game.moveCount, 1);
    });

    test('409 de movimiento duplicado no es error grave', () async {
      final auth = _authWith(
        MockClient((request) async => _json({'message': 'Ya existe'}, 409)),
      );
      final games = GameController(
        service: GameService(auth.service.client),
        auth: auth,
      );
      games.attachExisting(Game.fromJson(_gameJson()));
      await games.saveMove(
        SaveMoveInput.fromLastMove(
          move: const LastMoveInfo(
            piece: PieceType.pawn,
            color: PieceColor.white,
            from: 'e2',
            to: 'e4',
            fromComputer: false,
            san: 'e4',
          ),
          ply: 1,
          fenAfter: _afterE4,
          status: GamePlayStatus.inProgress,
        ),
      );
      expect(games.syncMessage, isNull);
      expect(games.syncStatusForPly(1), MoveSyncStatus.synced);
      games.dispose();
    });

    test('reintento no duplica el ply', () async {
      var movePosts = 0;
      final auth = _authWith(MockClient((request) async {
        if (request.url.path.endsWith('/moves')) {
          movePosts += 1;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['ply'], 1);
          if (movePosts == 1) {
            return _json({'message': 'falló'}, 500);
          }
          return _json({
            'game': _gameJson(currentFen: _afterE4, moveCount: 1),
          }, 201);
        }
        return _json({}, 404);
      }));
      final games = GameController(
        service: GameService(auth.service.client),
        auth: auth,
      );
      addTearDown(games.dispose);
      games.attachExisting(Game.fromJson(_gameJson()));
      await games.saveMove(_e4Move());
      expect(games.syncStatusForPly(1), MoveSyncStatus.failed);
      await games.retrySync();
      expect(games.syncStatusForPly(1), MoveSyncStatus.synced);
      expect(movePosts, 2);
    });

    test('no crea dos partidas en paralelo', () async {
      var creates = 0;
      final auth = _authWith(MockClient((request) async {
        if (request.method == 'POST' && request.url.path == '/api/games') {
          creates += 1;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return _json({'game': _gameJson(id: 'g-unique')}, 201);
        }
        return _json({}, 404);
      }));
      final games = GameController(
        service: GameService(auth.service.client),
        auth: auth,
      );
      addTearDown(games.dispose);
      final results = await Future.wait([
        games.createGame(
          playerColor: PieceColor.white,
          difficulty: DifficultyLevel.beginner,
          initialFen: startingFen,
        ),
        games.createGame(
          playerColor: PieceColor.white,
          difficulty: DifficultyLevel.beginner,
          initialFen: startingFen,
        ),
      ]);
      expect(creates, 1);
      expect(results[0]?.id, 'g-unique');
      expect(results[1]?.id, 'g-unique');
    });

    test('logout limpia partidas locales', () async {
      final auth = _authWith(MockClient((request) async {
        return _json({
          'games': [_gameJson()],
          'page': 1,
          'limit': 20,
          'total': 1,
        });
      }));
      final games = GameController(
        service: GameService(auth.service.client),
        auth: auth,
      );
      addTearDown(games.dispose);
      await games.loadGames();
      expect(games.games, hasLength(1));
      await auth.logout();
      expect(games.games, isEmpty);
      expect(games.selected, isNull);
      expect(games.active, isNull);
    });

    test('cambio de cuenta no conserva partidas anteriores', () async {
      var owner = 'A';
      final auth = _authWith(MockClient((request) async {
        if (request.url.path == '/api/auth/login') {
          return _json({
            'accessToken': 'tok-b',
            'user': {
              'id': 'uB',
              'email': 'b@example.com',
              'displayName': 'B',
            },
          });
        }
        return _json({
          'games': [_gameJson(id: owner == 'A' ? 'game-a' : 'game-b')],
          'page': 1,
          'limit': 20,
          'total': 1,
        });
      }));
      final games = GameController(
        service: GameService(auth.service.client),
        auth: auth,
      );
      addTearDown(games.dispose);
      await games.loadGames();
      expect(games.games.single.id, 'game-a');
      await auth.logout();
      expect(games.games, isEmpty);
      owner = 'B';
      await auth.login(email: 'b@example.com', password: 'secreto12');
      await games.loadGames();
      expect(games.games.single.id, 'game-b');
    });

    test('invitado no carga partidas remotas', () async {
      var called = false;
      final auth = _authWith(
        MockClient((request) async {
          called = true;
          return _json({}, 404);
        }),
        status: AuthStatus.guest,
      );
      final games = GameController(
        service: GameService(auth.service.client),
        auth: auth,
      );
      addTearDown(games.dispose);
      await games.loadGames();
      expect(called, isFalse);
      expect(games.games, isEmpty);
    });

    test('paginación pide page y limit 20', () async {
      final pages = <String>[];
      final auth = _authWith(MockClient((request) async {
        pages.add(request.url.query);
        final page = request.url.queryParameters['page'] ?? '1';
        if (page == '1') {
          return _json({
            'games': [for (var i = 0; i < 20; i++) _gameJson(id: 'g$i')],
            'page': 1,
            'limit': 20,
            'total': 21,
          });
        }
        return _json({
          'games': [_gameJson(id: 'g20')],
          'page': 2,
          'limit': 20,
          'total': 21,
        });
      }));
      final games = GameController(
        service: GameService(auth.service.client),
        auth: auth,
      );
      addTearDown(games.dispose);
      await games.loadGames();
      expect(pages.first, contains('page=1'));
      expect(pages.first, contains('limit=20'));
      expect(games.hasMore, isTrue);
      await games.loadMoreGames();
      expect(games.games, hasLength(21));
      expect(games.hasMore, isFalse);
    });

    test('finalizar partida', () async {
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, '/api/games/g1/finish');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['result'], 'WHITE_WIN');
          return _json({
            'game': _gameJson(status: 'FINISHED', result: 'WHITE_WIN'),
          });
        }),
        baseUrl: 'http://localhost:3001',
      );
      api.authToken = 'tok';
      final game = await GameService(api).finishGame(
        gameId: 'g1',
        result: GameResult.whiteWin,
        finalFen: startingFen,
      );
      expect(game.status, GameStatus.finished);
    });

    test('abandonar partida', () async {
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, '/api/games/g1/abandon');
          return _json({'game': _gameJson(status: 'ABANDONED')});
        }),
        baseUrl: 'http://localhost:3001',
      );
      api.authToken = 'tok';
      final game = await GameService(api).abandonGame('g1');
      expect(game.status, GameStatus.abandoned);
    });

    test('listar partidas', () async {
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, '/api/games');
          return _json({
            'games': [_gameJson(), _gameJson(id: 'g2', status: 'FINISHED')],
            'page': 1,
            'limit': 20,
            'total': 2,
          });
        }),
        baseUrl: 'http://localhost:3001',
      );
      api.authToken = 'tok';
      final page = await GameService(api).listGames();
      expect(page.total, 2);
      expect(page.games, hasLength(2));
    });

    test('cargar partida', () async {
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.url.path, '/api/games/g1');
          return _json({
            'game': _gameJson(moves: [_moveJson()]),
          });
        }),
        baseUrl: 'http://localhost:3001',
      );
      api.authToken = 'tok';
      final game = await GameService(api).getGame('g1');
      expect(game.moves, hasLength(1));
    });

    test('401 usa el cliente existente', () async {
      final api = ApiClient(
        client: MockClient((request) async => _json({'message': 'caducado'}, 401)),
        baseUrl: 'http://localhost:3001',
      );
      final auth = AuthController(
        service: AuthService(client: api, tokenStore: MemoryTokenStore()),
        restoreOnStart: false,
        initialStatus: AuthStatus.authenticated,
      );
      api.onUnauthorized = auth.handleUnauthorized;
      addTearDown(auth.dispose);
      final games = GameController(service: GameService(api), auth: auth);
      await games.loadGames();
      expect(auth.status, AuthStatus.unauthenticated);
      expect(auth.errorMessage, contains('caducado'));
    });

    test('error de red al listar', () async {
      final auth = _authWith(
        MockClient((request) async {
          throw Exception('sin red');
        }),
      );
      final games = GameController(
        service: GameService(auth.service.client),
        auth: auth,
      );
      await games.loadGames();
      expect(games.errorMessage, 'No se pudieron cargar tus partidas.');
    });
  });

  group('GameScreen persistencia', () {
    testWidgets('invitado no crea partida ni guarda jugadas', (tester) async {
      var gamesCalled = false;
      final auth = _authWith(
        MockClient((request) async {
          if (request.url.path.contains('/api/games')) {
            gamesCalled = true;
          }
          return _json({}, 404);
        }),
        status: AuthStatus.guest,
      );
      final chess = ChessGameController();
      addTearDown(chess.dispose);
      await _pumpGame(tester, auth: auth, chess: chess);
      chess.tryMoveAlgebraic(from: 'e2', to: 'e4');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(gamesCalled, isFalse);
      expect(chess.position.pieceAtAlgebraic('e4')?.type, PieceType.pawn);
    });

    testWidgets('usuario autenticado crea partida y guarda la jugada',
        (tester) async {
      final paths = <String>[];
      final auth = _authWith(MockClient((request) async {
        paths.add(request.url.path);
        if (request.method == 'POST' && request.url.path == '/api/games') {
          return _json({'game': _gameJson()}, 201);
        }
        if (request.url.path == '/api/games/g1/moves') {
          return _json({
            'game': _gameJson(currentFen: _afterE4, moveCount: 1),
          }, 201);
        }
        return _json({}, 404);
      }));
      final chess = ChessGameController();
      addTearDown(chess.dispose);
      await _pumpGame(tester, auth: auth, chess: chess);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(paths, contains('/api/games'));
      chess.tryMoveAlgebraic(from: 'e2', to: 'e4');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(paths, contains('/api/games/g1/moves'));
    });

    testWidgets('error al guardar no deshace la jugada', (tester) async {
      final auth = _authWith(MockClient((request) async {
        if (request.method == 'POST' && request.url.path == '/api/games') {
          return _json({'game': _gameJson()}, 201);
        }
        if (request.url.path.endsWith('/moves')) {
          return _json({'message': 'falló'}, 500);
        }
        return _json({}, 404);
      }));
      final chess = ChessGameController();
      addTearDown(chess.dispose);
      await _pumpGame(tester, auth: auth, chess: chess);
      await tester.pump(const Duration(milliseconds: 50));
      chess.tryMoveAlgebraic(from: 'e2', to: 'e4');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(chess.position.pieceAtAlgebraic('e4')?.type, PieceType.pawn);
      expect(find.text('No se pudo sincronizar la jugada.'), findsOneWidget);
      expect(find.text('Reintentar sincronización'), findsOneWidget);
    });

    testWidgets('guarda también el movimiento de Stockfish', (tester) async {
      final paths = <String>[];
      final auth = _authWith(MockClient((request) async {
        paths.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/games' && request.method == 'POST') {
          return _json({'game': _gameJson()}, 201);
        }
        if (request.url.path.endsWith('/moves')) {
          return _json({
            'game': _gameJson(moveCount: paths.where((p) => p.contains('/moves')).length),
          }, 201);
        }
        return _json({}, 404);
      }));
      final engine = FakeStockfishEngine(nextBestMove: 'e7e5');
      final stockfish = StockfishService(engine: engine);
      final chess = ChessGameController(
        setup: GameSetup.defaults(),
        stockfish: stockfish,
      );
      addTearDown(chess.dispose);
      await _pumpGame(tester, auth: auth, chess: chess, stockfish: stockfish);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      chess.tryMoveAlgebraic(from: 'e2', to: 'e4');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        paths.where((path) => path.contains('/moves')).length,
        greaterThanOrEqualTo(2),
      );
    });

    testWidgets('finaliza automáticamente en mate', (tester) async {
      var finishedResult = '';
      final auth = _authWith(MockClient((request) async {
        if (request.url.path == '/api/games' && request.method == 'POST') {
          return _json({'game': _gameJson()}, 201);
        }
        if (request.url.path.endsWith('/moves')) {
          return _json({'game': _gameJson(moveCount: 1)}, 201);
        }
        if (request.url.path.endsWith('/finish')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          finishedResult = body['result'] as String? ?? '';
          return _json({
            'game': _gameJson(status: 'FINISHED', result: 'WHITE_WIN'),
          });
        }
        return _json({}, 404);
      }));
      const fen = '6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1';
      final chess = ChessGameController.fromFen(fen);
      addTearDown(chess.dispose);
      await _pumpGame(
        tester,
        auth: auth,
        chess: chess,
        setup: const GameSetup(
          color: PieceColorChoice.white,
          difficulty: DifficultyLevel.beginner,
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final played = chess.tryMoveAlgebraic(from: 'e1', to: 'e8');
      expect(played.isSuccess, isTrue);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(chess.status, GamePlayStatus.checkmate);
      expect(finishedResult, 'WHITE_WIN');
    });

    testWidgets('abandonar partida autenticada', (tester) async {
      var abandoned = false;
      final auth = _authWith(MockClient((request) async {
        if (request.url.path == '/api/games' && request.method == 'POST') {
          return _json({'game': _gameJson()}, 201);
        }
        if (request.url.path.endsWith('/abandon')) {
          abandoned = true;
          return _json({'game': _gameJson(status: 'ABANDONED')});
        }
        return _json({}, 404);
      }));
      final chess = ChessGameController();
      addTearDown(chess.dispose);
      await _pumpGame(tester, auth: auth, chess: chess);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final abandon = find.text('Abandonar partida');
      await tester.ensureVisible(abandon);
      await tester.tap(abandon);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(abandoned, isTrue);
    });

    testWidgets('reanudar usa currentFen', (tester) async {
      final setup = GameSetup(
        color: PieceColorChoice.white,
        difficulty: DifficultyLevel.beginner,
        remoteGameId: 'g1',
        resumeFen: _afterE4,
        resumeHistorySan: const ['e4'],
      );
      final chess = ChessGameController(setup: setup);
      addTearDown(chess.dispose);
      final auth = _authWith(MockClient((request) async {
        if (request.url.path == '/api/games/g1') {
          return _json({
            'game': _gameJson(
              currentFen: _afterE4,
              moveCount: 1,
              moves: [_moveJson()],
            ),
          });
        }
        return _json({}, 404);
      }));
      await _pumpGame(tester, auth: auth, chess: chess, setup: setup);
      await tester.pump();
      expect(chess.fen, _afterE4);
      expect(chess.turn, PieceColor.black);
      expect(find.textContaining('1. e4'), findsWidgets);
    });

    testWidgets('reanudar con negras mantiene orientación', (tester) async {
      const currentFen =
          'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1';
      final setup = GameSetup(
        color: PieceColorChoice.black,
        difficulty: DifficultyLevel.beginner,
        remoteGameId: 'g1',
        resumeFen: currentFen,
        resumeHistorySan: const ['e4'],
      );
      final chess = ChessGameController(setup: setup);
      addTearDown(chess.dispose);
      expect(chess.whiteAtBottom, isFalse);
      expect(chess.humanColor, PieceColor.black);
      expect(chess.turn, PieceColor.black);
      expect(chess.canHumanMove, isTrue);
      final auth = _authWith(MockClient((request) async {
        if (request.url.path == '/api/games/g1') {
          return _json({
            'game': {
              ..._gameJson(currentFen: currentFen, moveCount: 1),
              'playerColor': 'BLACK',
              'moves': [_moveJson()],
            },
          });
        }
        return _json({}, 404);
      }));
      await _pumpGame(tester, auth: auth, chess: chess, setup: setup);
      await tester.pump();
      expect(chess.fen, currentFen);
      expect(find.textContaining('negras abajo'), findsWidgets);
    });
  });

  group('Pantallas de partidas', () {
    testWidgets('lista partidas y estado vacío', (tester) async {
      final auth = _authWith(MockClient((request) async {
        return _json({'games': [], 'page': 1, 'limit': 20, 'total': 0});
      }));
      await _pumpScoped(
        tester,
        auth: auth,
        child: const GamesListScreen(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Todavía no tienes partidas guardadas.'), findsOneWidget);
      expect(find.text('Jugar una partida'), findsOneWidget);
    });

    testWidgets('error al listar partidas', (tester) async {
      final auth = _authWith(MockClient((request) async {
        return _json({'message': 'falló'}, 500);
      }));
      await _pumpScoped(
        tester,
        auth: auth,
        child: const GamesListScreen(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('No se pudieron cargar tus partidas.'), findsOneWidget);
    });

    testWidgets('partida activa muestra Continuar', (tester) async {
      final auth = _authWith(MockClient((request) async {
        return _json({'game': _gameJson(moves: [_moveJson()])});
      }));
      await _pumpScoped(
        tester,
        auth: auth,
        child: const GameDetailScreen(gameId: 'g1'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Continuar partida'), findsOneWidget);
    });

    testWidgets('partida terminada no muestra Continuar', (tester) async {
      final auth = _authWith(MockClient((request) async {
        return _json({
          'game': _gameJson(
            status: 'FINISHED',
            result: 'DRAW',
            finalFen: startingFen,
          ),
        });
      }));
      await _pumpScoped(
        tester,
        auth: auth,
        child: const GameDetailScreen(gameId: 'g1'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Continuar partida'), findsNothing);
      expect(find.textContaining('Terminada'), findsWidgets);
    });

    testWidgets('error al cargar detalle', (tester) async {
      final auth = _authWith(MockClient((request) async {
        return _json({'message': 'falló'}, 500);
      }));
      await _pumpScoped(
        tester,
        auth: auth,
        child: const GameDetailScreen(gameId: 'g1'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('No se pudo cargar la partida.'), findsOneWidget);
    });

    testWidgets('partida abandonada no muestra Continuar', (tester) async {
      final auth = _authWith(MockClient((request) async {
        return _json({
          'game': _gameJson(status: 'ABANDONED', currentFen: _afterE4),
        });
      }));
      await _pumpScoped(
        tester,
        auth: auth,
        child: const GameDetailScreen(gameId: 'g1'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Continuar partida'), findsNothing);
      expect(find.textContaining('Abandonada'), findsWidgets);
    });

    testWidgets('partida inexistente', (tester) async {
      final auth = _authWith(MockClient((request) async {
        return _json({'message': 'La partida no existe.'}, 404);
      }));
      await _pumpScoped(
        tester,
        auth: auth,
        child: const GameDetailScreen(gameId: 'g1'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('No se encontró la partida.'), findsOneWidget);
    });

    testWidgets('cargar más partidas', (tester) async {
      final auth = _authWith(MockClient((request) async {
        final page = request.url.queryParameters['page'] ?? '1';
        if (page == '1') {
          return _json({
            'games': [for (var i = 0; i < 20; i++) _gameJson(id: 'g$i')],
            'page': 1,
            'limit': 20,
            'total': 21,
          });
        }
        return _json({
          'games': [_gameJson(id: 'g20')],
          'page': 2,
          'limit': 20,
          'total': 21,
        });
      }));
      await _pumpScoped(
        tester,
        auth: auth,
        child: const GamesListScreen(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final more = find.text('Cargar más');
      expect(more, findsOneWidget);
      await tester.ensureVisible(more);
      await tester.tap(more);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.text('Cargar más'), findsNothing);
    });
  });
}

SaveMoveInput _e4Move() {
  return SaveMoveInput.fromLastMove(
    move: const LastMoveInfo(
      piece: PieceType.pawn,
      color: PieceColor.white,
      from: 'e2',
      to: 'e4',
      fromComputer: false,
      san: 'e4',
    ),
    ply: 1,
    fenAfter: _afterE4,
    status: GamePlayStatus.inProgress,
  );
}

AuthController _authWith(
  MockClient client, {
  AuthStatus status = AuthStatus.authenticated,
}) {
  final api = ApiClient(client: client, baseUrl: 'http://localhost:3001');
  if (status == AuthStatus.authenticated) {
    api.authToken = 'tok';
  }
  final auth = AuthController(
    service: AuthService(client: api, tokenStore: MemoryTokenStore()),
    restoreOnStart: false,
    initialStatus: status,
  );
  api.onUnauthorized = auth.handleUnauthorized;
  return auth;
}

Future<void> _pumpScoped(
  WidgetTester tester, {
  required AuthController auth,
  required Widget child,
}) async {
  addTearDown(auth.dispose);
  final games = GameController(
    service: GameService(auth.service.client),
    auth: auth,
  );
  addTearDown(games.dispose);
  final a11y = AccessibilityController();
  addTearDown(a11y.dispose);
  await tester.binding.setSurfaceSize(const Size(420, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    AccessibilityScope(
      controller: a11y,
      child: AuthScope(
        controller: auth,
        child: GameScope(
          controller: games,
          child: MaterialApp(home: child),
        ),
      ),
    ),
  );
}

Future<void> _pumpGame(
  WidgetTester tester, {
  required AuthController auth,
  required ChessGameController chess,
  GameSetup? setup,
  StockfishService? stockfish,
}) async {
  addTearDown(auth.dispose);
  final games = GameController(
    service: GameService(auth.service.client),
    auth: auth,
  );
  addTearDown(games.dispose);
  final a11y = AccessibilityController();
  addTearDown(a11y.dispose);
  await tester.binding.setSurfaceSize(const Size(420, 2200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    AccessibilityScope(
      controller: a11y,
      child: AuthScope(
        controller: auth,
        child: GameScope(
          controller: games,
          child: MaterialApp(
            home: GameScreen(
              setup: setup ?? GameSetup.defaults(),
              controller: chess,
              stockfish: stockfish,
              speechService: FakeSpeechService(),
              speechOutput: FakeSpeechOutputService(),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}
