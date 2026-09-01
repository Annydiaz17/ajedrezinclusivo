import 'dart:async';
import 'dart:math';

import 'package:ajedrez_inclusivo/features/chess/chess_board.dart';
import 'package:ajedrez_inclusivo/features/chess/services/chess_game_controller.dart';
import 'package:ajedrez_inclusivo/features/chess/services/fake_stockfish_engine.dart';
import 'package:ajedrez_inclusivo/features/chess/services/stockfish_engine.dart';
import 'package:ajedrez_inclusivo/features/chess/services/stockfish_service.dart';
import 'package:ajedrez_inclusivo/features/chess/services/uci_best_move.dart';
import 'package:ajedrez_inclusivo/models/ai_search_settings.dart';
import 'package:ajedrez_inclusivo/models/board_coord.dart';
import 'package:ajedrez_inclusivo/models/chess_board_position.dart';
import 'package:ajedrez_inclusivo/models/chess_piece.dart';
import 'package:ajedrez_inclusivo/models/game_play_state.dart';
import 'package:ajedrez_inclusivo/models/game_setup.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Configuración de color y dificultad', () {
    test('usuario blancas', () {
      final game = ChessGameController(
        setup: const GameSetup(
          color: PieceColorChoice.white,
          difficulty: DifficultyLevel.beginner,
        ),
      );
      expect(game.humanColor, PieceColor.white);
      expect(game.whiteAtBottom, isTrue);
      expect(game.canHumanMove, isTrue);
    });

    test('usuario negras', () {
      final game = ChessGameController(
        setup: const GameSetup(
          color: PieceColorChoice.black,
          difficulty: DifficultyLevel.beginner,
        ),
      );
      expect(game.humanColor, PieceColor.black);
      expect(game.computerColor, PieceColor.white);
      expect(game.whiteAtBottom, isFalse);
    });

    test('color aleatorio cubre ambos bandos según Random', () {
      final colors = <PieceColor>{};
      for (var seed = 0; seed < 40; seed++) {
        final game = ChessGameController(
          setup: const GameSetup(
            color: PieceColorChoice.random,
            difficulty: DifficultyLevel.easy,
          ),
          random: Random(seed),
        );
        colors.add(game.humanColor);
      }
      expect(colors, containsAll([PieceColor.white, PieceColor.black]));
    });

    test('dificultad principiante', () {
      final settings =
          AiSearchSettings.forDifficulty(DifficultyLevel.beginner);
      expect(settings.depth, 2);
      expect(settings.goCommand, contains('depth 2'));
    });

    test('dificultad fácil', () {
      expect(
        AiSearchSettings.forDifficulty(DifficultyLevel.easy).depth,
        5,
      );
    });

    test('dificultad intermedio', () {
      expect(
        AiSearchSettings.forDifficulty(DifficultyLevel.intermediate).depth,
        8,
      );
    });

    test('dificultad avanzado', () {
      expect(
        AiSearchSettings.forDifficulty(DifficultyLevel.advanced).depth,
        12,
      );
    });
  });

  group('UciBestMove', () {
    test('parsea bestmove e7e5', () {
      final move = UciBestMove.tryParse('bestmove e7e5');
      expect(move?.from, 'e7');
      expect(move?.to, 'e5');
      expect(move?.promotion, isNull);
    });

    test('parsea promoción e7e8q', () {
      final move = UciBestMove.tryParse('bestmove e7e8q ponder e2e4');
      expect(move?.from, 'e7');
      expect(move?.to, 'e8');
      expect(move?.promotion, PromotionChoice.queen);
    });
  });

  group('Flujo de partida con fake Stockfish', () {
    test('initialize escucha stdout después de arrancar el motor', () async {
      final engine = _StdoutAfterStartEngine();
      final stockfish = StockfishService(engine: engine);
      addTearDown(stockfish.dispose);
      await stockfish.initialize(
        timeout: const Duration(seconds: 2),
      );
      expect(stockfish.isReady, isTrue);
      expect(engine.commands, containsAll(['uci', 'isready']));
    });

    test('usuario blancas comienza jugando', () async {
      final engine = FakeStockfishEngine(nextBestMove: 'e7e5');
      final stockfish = StockfishService(engine: engine);
      final game = ChessGameController(
        setup: const GameSetup(
          color: PieceColorChoice.white,
          difficulty: DifficultyLevel.beginner,
        ),
        stockfish: stockfish,
      );
      await game.startMatch();
      expect(game.canHumanMove, isTrue);
      expect(game.turn, PieceColor.white);
      expect(game.halfMoveCount, 0);
      game.dispose();
    });

    test('usuario negras provoca movimiento automático de Stockfish', () async {
      final engine = FakeStockfishEngine(nextBestMove: 'e2e4');
      final stockfish = StockfishService(engine: engine);
      final game = ChessGameController(
        setup: const GameSetup(
          color: PieceColorChoice.black,
          difficulty: DifficultyLevel.beginner,
        ),
        stockfish: stockfish,
      );
      await game.startMatch();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(game.halfMoveCount, 1);
      expect(game.turn, PieceColor.black);
      expect(game.canHumanMove, isTrue);
      expect(game.position.pieceAtAlgebraic('e4')?.type, PieceType.pawn);
      expect(engine.lastPositionFen, isNotNull);
      game.dispose();
    });

    test('mientras la IA piensa no se permiten movimientos del usuario',
        () async {
      final engine = FakeStockfishEngine(
        nextBestMove: 'e7e5',
        responseDelay: const Duration(milliseconds: 80),
      );
      final stockfish = StockfishService(engine: engine);
      final game = ChessGameController(
        setup: const GameSetup(
          color: PieceColorChoice.white,
          difficulty: DifficultyLevel.beginner,
        ),
        stockfish: stockfish,
      );
      await game.startMatch();
      game.tryMoveAlgebraic(from: 'e2', to: 'e4');
      expect(game.isComputerThinking, isTrue);
      expect(game.canHumanMove, isFalse);
      expect(stockfish.status, OpponentEngineStatus.thinking);
      final blocked = game.tryMoveAlgebraic(from: 'd2', to: 'd4');
      expect(blocked.isSuccess, isFalse);
      expect(game.position.pieceAtAlgebraic('d2')?.type, PieceType.pawn);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(game.canHumanMove, isTrue);
      expect(stockfish.status, OpponentEngineStatus.ready);
      expect(game.turn, PieceColor.white);
      game.dispose();
    });

    test('el movimiento de Stockfish se valida con chess_controller', () async {
      final engine = FakeStockfishEngine(nextBestMove: 'e2e5');
      final stockfish = StockfishService(engine: engine);
      final game = ChessGameController(
        setup: const GameSetup(
          color: PieceColorChoice.white,
          difficulty: DifficultyLevel.beginner,
        ),
        stockfish: stockfish,
      );
      await game.startMatch();
      game.tryMoveAlgebraic(from: 'e2', to: 'e4');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(game.position.pieceAtAlgebraic('e2'), isNull);
      expect(game.position.pieceAtAlgebraic('e4')?.color, PieceColor.white);
      expect(game.announcement, contains('No se pudo aplicar'));
      game.dispose();
    });

    test('error de Stockfish no rompe la partida', () async {
      final engine = FakeStockfishEngine(failToStart: true);
      final stockfish = StockfishService(engine: engine);
      final game = ChessGameController(
        setup: const GameSetup(
          color: PieceColorChoice.white,
          difficulty: DifficultyLevel.beginner,
        ),
        stockfish: stockfish,
      );
      await game.startMatch();
      expect(game.opponentStatus, OpponentEngineStatus.error);
      expect(game.announcement, contains('No se pudo iniciar'));
      expect(game.fen.contains('KQkq'), isTrue);
      game.dispose();
    });

    test('partida terminada no solicita otra jugada de IA', () async {
      const fen =
          'rnb1kbnr/pppp1ppp/8/4p3/6Pq/5P2/PPPPP2P/RNBQKBNR w KQkq - 1 3';
      final engine = FakeStockfishEngine(nextBestMove: 'e2e4');
      final stockfish = StockfishService(engine: engine);
      final game = ChessGameController.fromFen(
        fen,
        setup: const GameSetup(
          color: PieceColorChoice.white,
          difficulty: DifficultyLevel.beginner,
        ),
        stockfish: stockfish,
      );
      expect(game.isGameOver, isTrue);
      await game.startMatch();
      await game.requestComputerMove();
      expect(engine.commands.where((c) => c.startsWith('go ')), isEmpty);
      game.dispose();
    });

    test('al reanudar WHITE con turno BLACK mueve Stockfish una vez', () async {
      const fen =
          'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1';
      final engine = FakeStockfishEngine(nextBestMove: 'e7e5');
      final stockfish = StockfishService(engine: engine);
      final game = ChessGameController(
        setup: const GameSetup(
          color: PieceColorChoice.white,
          difficulty: DifficultyLevel.beginner,
          resumeFen: fen,
          resumeHistorySan: ['e4'],
        ),
        stockfish: stockfish,
      );
      expect(game.turn, PieceColor.black);
      expect(game.whiteAtBottom, isTrue);
      await game.startMatch(resumed: true);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(game.halfMoveCount, 2);
      expect(game.turn, PieceColor.white);
      expect(engine.commands.where((c) => c.startsWith('go ')), hasLength(1));
      game.dispose();
    });

    test('al reanudar BLACK con turno WHITE mueve Stockfish una vez', () async {
      final engine = FakeStockfishEngine(nextBestMove: 'e2e4');
      final stockfish = StockfishService(engine: engine);
      final game = ChessGameController(
        setup: const GameSetup(
          color: PieceColorChoice.black,
          difficulty: DifficultyLevel.beginner,
        ),
        stockfish: stockfish,
      );
      expect(game.turn, PieceColor.white);
      expect(game.whiteAtBottom, isFalse);
      await game.startMatch(resumed: true);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(game.halfMoveCount, 1);
      expect(game.turn, PieceColor.black);
      expect(game.canHumanMove, isTrue);
      expect(engine.commands.where((c) => c.startsWith('go ')), hasLength(1));
      game.dispose();
    });

    test('al reanudar WHITE con su turno Stockfish no mueve', () async {
      final engine = FakeStockfishEngine(nextBestMove: 'e7e5');
      final stockfish = StockfishService(engine: engine);
      final game = ChessGameController(
        setup: GameSetup.defaults(),
        stockfish: stockfish,
      );
      await game.startMatch(resumed: true);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(game.halfMoveCount, 0);
      expect(game.canHumanMove, isTrue);
      expect(engine.commands.where((c) => c.startsWith('go ')), isEmpty);
      game.dispose();
    });

    test('dispose detiene y libera Stockfish', () async {
      final engine = FakeStockfishEngine();
      final stockfish = StockfishService(engine: engine);
      final game = ChessGameController(
        setup: GameSetup.defaults(),
        stockfish: stockfish,
      );
      await game.startMatch();
      game.dispose();
      expect(engine.disposed, isTrue);
      expect(stockfish.status, OpponentEngineStatus.disposed);
    });
  });

  group('Orientación del tablero', () {
    testWidgets('usuario blancas → orientación normal y e2 sigue siendo e2',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              height: 320,
              child: ChessBoard(
                position: ChessBoardPosition.initial(),
                orientationWhiteAtBottom: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.bySemanticsLabel('Tablero de ajedrez, orientación blancas abajo'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Casilla e2, peón blanco'), findsOneWidget);
      expect(BoardCoord.parse('e2').algebraic, 'e2');
    });

    testWidgets('usuario negras → tablero invertido visualmente', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              height: 320,
              child: ChessBoard(
                position: ChessBoardPosition.initial(),
                orientationWhiteAtBottom: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(
        find.bySemanticsLabel('Tablero de ajedrez, orientación negras abajo'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Casilla e2, peón blanco'), findsOneWidget);
      expect(find.bySemanticsLabel('Casilla e8, rey negro'), findsOneWidget);
    });
  });
}

/// Como el motor nativo: `stdout` está vacío hasta `start()`.
class _StdoutAfterStartEngine implements StockfishEngine {
  StreamController<String>? _stdout;
  final commands = <String>[];
  final _state = ValueNotifier<OpponentEngineStatus>(OpponentEngineStatus.idle);

  @override
  ValueListenable<OpponentEngineStatus> get state => _state;

  @override
  Stream<String> get stdout => _stdout?.stream ?? const Stream.empty();

  @override
  set stdin(String command) {
    commands.add(command);
    if (command == 'uci') {
      _stdout?.add('uciok');
    } else if (command == 'isready') {
      _stdout?.add('readyok');
    }
  }

  @override
  Future<void> start() async {
    _stdout = StreamController<String>.broadcast();
    _state.value = OpponentEngineStatus.ready;
  }

  @override
  void dispose() {
    _stdout?.close();
    _state.value = OpponentEngineStatus.disposed;
  }
}
