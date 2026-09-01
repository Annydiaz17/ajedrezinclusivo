import 'package:ajedrez_inclusivo/features/voice/narration/game_narrator.dart';
import 'package:ajedrez_inclusivo/features/voice/narration/move_narration.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_output_service.dart';
import 'package:ajedrez_inclusivo/models/chess_piece.dart';
import 'package:ajedrez_inclusivo/models/game_play_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pawnE2E4 = LastMoveInfo(
    piece: PieceType.pawn,
    color: PieceColor.white,
    from: 'e2',
    to: 'e4',
    fromComputer: false,
  );

  const knightG1F3 = LastMoveInfo(
    piece: PieceType.knight,
    color: PieceColor.white,
    from: 'g1',
    to: 'f3',
    fromComputer: false,
  );

  const rookCapture = LastMoveInfo(
    piece: PieceType.rook,
    color: PieceColor.white,
    from: 'a1',
    to: 'd5',
    fromComputer: false,
    captured: true,
  );

  const castle = LastMoveInfo(
    piece: PieceType.king,
    color: PieceColor.white,
    from: 'e1',
    to: 'g1',
    fromComputer: false,
    castleKingside: true,
  );

  const promotion = LastMoveInfo(
    piece: PieceType.pawn,
    color: PieceColor.white,
    from: 'e7',
    to: 'e8',
    fromComputer: false,
    promotion: PromotionChoice.queen,
  );

  group('Mensajes de movimiento', () {
    test('e2 → e4', () {
      expect(MoveNarration.describe(pawnE2E4), 'peón de e2 a e4');
      expect(
        MoveNarration.userMove(pawnE2E4),
        'Movimiento realizado. Peón de e2 a e4.',
      );
    });

    test('g1 → f3', () {
      expect(MoveNarration.describe(knightG1F3), 'caballo de g1 a f3');
    });

    test('captura', () {
      expect(MoveNarration.describe(rookCapture), 'torre captura en d5');
      expect(
        MoveNarration.sentence(MoveNarration.describe(rookCapture)),
        'Torre captura en d5.',
      );
    });

    test('enroque', () {
      expect(MoveNarration.describe(castle), 'enroque corto');
      expect(MoveNarration.userMove(castle), 'Movimiento realizado. Enroque corto.');
    });

    test('promoción', () {
      expect(
        MoveNarration.describe(promotion),
        'peón promocionado a dama',
      );
    });

    test('movimiento de la computadora', () {
      const computerPawn = LastMoveInfo(
        piece: PieceType.pawn,
        color: PieceColor.black,
        from: 'e7',
        to: 'e5',
        fromComputer: true,
      );
      expect(
        MoveNarration.computerMove(computerPawn),
        'La computadora mueve peón de e7 a e5.',
      );
    });
  });

  group('Mensajes de jaque y mate', () {
    test('jaque', () {
      expect(
        MoveNarration.check(PieceColor.black),
        'Jaque al rey negro.',
      );
    });

    test('mate del usuario', () {
      expect(
        MoveNarration.checkmate(humanWon: true),
        'Jaque mate. Has ganado.',
      );
    });

    test('mate de la computadora', () {
      expect(
        MoveNarration.checkmate(humanWon: false),
        'Jaque mate. Gana la computadora.',
      );
    });

    test('tablas', () {
      expect(MoveNarration.draw, 'La partida terminó en tablas.');
    });
  });

  group('GameNarrator', () {
    test('narra jaque tras un movimiento', () async {
      final tts = FakeSpeechOutputService();
      final narrator = GameNarrator(tts);
      await narrator.userMove(
        move: knightG1F3,
        status: GamePlayStatus.check,
        sideToMove: PieceColor.black,
        humanWon: null,
      );
      expect(tts.spoken, [
        'Movimiento realizado. Caballo de g1 a f3.',
        'Jaque al rey negro.',
      ]);
    });

    test('narra mate con prioridad y no anuncia el turno', () async {
      final tts = FakeSpeechOutputService();
      final narrator = GameNarrator(tts);
      await narrator.computerMove(
        move: const LastMoveInfo(
          piece: PieceType.queen,
          color: PieceColor.black,
          from: 'h4',
          to: 'e1',
          fromComputer: true,
        ),
        status: GamePlayStatus.checkmate,
        sideToMove: PieceColor.white,
        humanWon: false,
      );
      expect(tts.spoken, [
        'La computadora mueve dama de h4 a e1.',
        'Jaque mate. Gana la computadora.',
      ]);
    });
  });
}
