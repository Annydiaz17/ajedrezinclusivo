import 'package:ajedrez_inclusivo/features/chess/services/chess_game_controller.dart';
import 'package:ajedrez_inclusivo/models/chess_piece.dart';
import 'package:ajedrez_inclusivo/models/game_play_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChessGameController', () {
    test('la partida comienza con blancas', () {
      final game = ChessGameController();
      expect(game.turn, PieceColor.white);
      expect(game.status, GamePlayStatus.inProgress);
      expect(game.halfMoveCount, 0);
    });

    test('e2 → e4 es legal y cambia el turno', () {
      final game = ChessGameController();
      final result = game.tryMoveAlgebraic(from: 'e2', to: 'e4');
      expect(result.isSuccess, isTrue);
      expect(game.turn, PieceColor.black);
      expect(game.lastMoveSan, isNotNull);
      expect(game.historySan, isNotEmpty);
    });

    test('e2 → e5 es ilegal y no modifica la posición', () {
      final game = ChessGameController();
      final fenBefore = game.fen;
      final result = game.tryMoveAlgebraic(from: 'e2', to: 'e5');
      expect(result.type, MoveAttemptResultType.illegal);
      expect(game.fen, fenBefore);
      expect(game.turn, PieceColor.white);
      expect(game.halfMoveCount, 0);
    });

    test('después de e2-e4, e2 queda vacía y e4 tiene peón blanco', () {
      final game = ChessGameController();
      game.tryMoveAlgebraic(from: 'e2', to: 'e4');
      expect(game.position.pieceAtAlgebraic('e2'), isNull);
      expect(
        game.position.pieceAtAlgebraic('e4'),
        const ChessPiece(type: PieceType.pawn, color: PieceColor.white),
      );
    });

    test('el historial contiene el movimiento realizado', () {
      final game = ChessGameController();
      game.tryMoveAlgebraic(from: 'e2', to: 'e4');
      expect(game.historySan.first, 'e4');
      expect(game.historyPairs.first, '1. e4');
    });

    test('deshacer restaura la posición inicial', () {
      final game = ChessGameController();
      final fenStart = game.fen;
      game.tryMoveAlgebraic(from: 'e2', to: 'e4');
      expect(game.undo(), isTrue);
      expect(game.fen, fenStart);
      expect(game.turn, PieceColor.white);
      expect(game.halfMoveCount, 0);
    });

    test('deshacer sin movimientos informa y no falla', () {
      final game = ChessGameController();
      expect(game.undo(), isFalse);
      expect(game.announcement, contains('No hay movimientos'));
    });

    test('detecta jaque en posición conocida', () {
      // Rey negro en e8, dama blanca en e4: jaque.
      const fen = '4k3/8/8/8/4Q3/8/8/4K3 b - - 0 1';
      final game = ChessGameController.fromFen(fen);
      expect(game.status, GamePlayStatus.check);
      expect(game.turn, PieceColor.black);
    });

    test('detecta jaque mate en posición conocida', () {
      // Mate del pastor simplificado / mate básico.
      const fen = 'rnb1kbnr/pppp1ppp/8/4p3/6Pq/5P2/PPPPP2P/RNBQKBNR w KQkq - 1 3';
      final game = ChessGameController.fromFen(fen);
      expect(game.status, GamePlayStatus.checkmate);
      expect(game.isGameOver, isTrue);
    });

    test('enroque corto se ejecuta correctamente', () {
      const fen = 'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1';
      final game = ChessGameController.fromFen(fen);
      final result = game.tryMoveAlgebraic(from: 'e1', to: 'g1');
      expect(result.isSuccess, isTrue);
      expect(
        game.position.pieceAtAlgebraic('g1')?.type,
        PieceType.king,
      );
      expect(
        game.position.pieceAtAlgebraic('f1')?.type,
        PieceType.rook,
      );
      expect(game.position.pieceAtAlgebraic('e1'), isNull);
      expect(game.position.pieceAtAlgebraic('h1'), isNull);
    });

    test('promoción requiere elegir pieza y luego promociona', () {
      const fen = '8/P7/8/8/8/8/8/4K2k w - - 0 1';
      final game = ChessGameController.fromFen(fen);

      final pending = game.tryMoveAlgebraic(from: 'a7', to: 'a8');
      expect(pending.needsPromotion, isTrue);
      expect(game.position.pieceAtAlgebraic('a7')?.type, PieceType.pawn);

      final promoted = game.tryMoveAlgebraic(
        from: 'a7',
        to: 'a8',
        promotion: PromotionChoice.queen,
      );
      expect(promoted.isSuccess, isTrue);
      expect(
        game.position.pieceAtAlgebraic('a8'),
        const ChessPiece(type: PieceType.queen, color: PieceColor.white),
      );
      expect(game.position.pieceAtAlgebraic('a7'), isNull);
    });

    test('captura al paso funciona en posición válida', () {
      const fen =
          'rnbqkbnr/ppp1p1pp/8/3pP3/8/8/PPPP1PPP/RNBQKBNR w KQkq d6 0 3';
      final game = ChessGameController.fromFen(fen);
      final result = game.tryMoveAlgebraic(from: 'e5', to: 'd6');
      expect(result.isSuccess, isTrue);
      expect(
        game.position.pieceAtAlgebraic('d6')?.type,
        PieceType.pawn,
      );
      expect(game.position.pieceAtAlgebraic('d5'), isNull);
      expect(game.position.pieceAtAlgebraic('e5'), isNull);
    });

    test('reiniciar limpia historial y vuelve a blancas', () {
      final game = ChessGameController();
      game.tryMoveAlgebraic(from: 'e2', to: 'e4');
      game.tryMoveAlgebraic(from: 'e7', to: 'e5');
      game.reset();
      expect(game.turn, PieceColor.white);
      expect(game.halfMoveCount, 0);
      expect(game.status, GamePlayStatus.inProgress);
      expect(game.position.pieceAtAlgebraic('e2')?.type, PieceType.pawn);
    });

    test('loadFromFen restaura currentFen sin usar solo el inicial', () {
      final game = ChessGameController();
      const currentFen =
          'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1';
      expect(game.loadFromFen(currentFen, historySan: const ['e4']), isTrue);
      expect(game.fen, currentFen);
      expect(game.turn, PieceColor.black);
      expect(game.historySan, ['e4']);
      expect(game.halfMoveCount, 1);
      expect(game.announcement, contains('Partida cargada'));
    });

    test('tras loadFromFen se puede seguir jugando', () {
      const currentFen =
          'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1';
      final game = ChessGameController.fromFen(
        currentFen,
        historySan: const ['e4'],
      );
      final result = game.tryMoveAlgebraic(from: 'e7', to: 'e5');
      expect(result.isSuccess, isTrue);
      expect(game.historySan, ['e4', 'e5']);
      expect(game.turn, PieceColor.white);
    });
  });
}
