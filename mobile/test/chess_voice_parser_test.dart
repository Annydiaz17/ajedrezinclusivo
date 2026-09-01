import 'package:ajedrez_inclusivo/features/voice/models/parsed_chess_command.dart';
import 'package:ajedrez_inclusivo/features/voice/parsers/chess_voice_parser.dart';
import 'package:ajedrez_inclusivo/features/voice/voice_messages.dart';
import 'package:ajedrez_inclusivo/models/chess_piece.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = ChessVoiceParser();

  group('Casillas', () {
    test('1. e2 → e2', () {
      expect(parser.parseSquare('e2'), 'e2');
    });

    test('2. e4 → e4', () {
      expect(parser.parseSquare('e4'), 'e4');
    });

    test('3. e dos → e2', () {
      expect(parser.parseSquare('e dos'), 'e2');
    });

    test('4. e cuatro → e4', () {
      expect(parser.parseSquare('e cuatro'), 'e4');
    });

    test('5. g uno → g1', () {
      expect(parser.parseSquare('g uno'), 'g1');
    });

    test('a cuatro → a4', () {
      expect(parser.parseSquare('a cuatro'), 'a4');
    });
  });

  group('Movimientos origen-destino', () {
    test('6. e2 e4 → e2 → e4', () {
      final result = parser.parse('e2 e4');
      expect(result.isSuccess, isTrue);
      expect(result.command!.from, 'e2');
      expect(result.command!.to, 'e4');
    });

    test('7. e2 a e4 → e2 → e4', () {
      final result = parser.parse('e2 a e4');
      expect(result.command!.from, 'e2');
      expect(result.command!.to, 'e4');
    });

    test('8. de e2 a e4 → e2 → e4', () {
      final result = parser.parse('de e2 a e4');
      expect(result.command!.from, 'e2');
      expect(result.command!.to, 'e4');
    });

    test('9. mueve e2 a e4 → e2 → e4', () {
      final result = parser.parse('mueve e2 a e4');
      expect(result.command!.from, 'e2');
      expect(result.command!.to, 'e4');
    });

    test('10. mueve el peón de e2 a e4 → e2 → e4', () {
      final result = parser.parse('mueve el peón de e2 a e4');
      expect(result.isSuccess, isTrue);
      expect(result.command!.from, 'e2');
      expect(result.command!.to, 'e4');
      expect(result.command!.piece, PieceType.pawn);
    });

    test('11. peón de e2 a e4 → e2 → e4', () {
      final result = parser.parse('peón de e2 a e4');
      expect(result.command!.from, 'e2');
      expect(result.command!.to, 'e4');
      expect(result.command!.piece, PieceType.pawn);
    });

    test('12. mueve el caballo de g1 a f3 → g1 → f3', () {
      final result = parser.parse('mueve el caballo de g1 a f3');
      expect(result.command!.from, 'g1');
      expect(result.command!.to, 'f3');
      expect(result.command!.piece, PieceType.knight);
    });

    test('formas habladas: peón de e dos a e cuatro', () {
      final result = parser.parse('peón de e dos a e cuatro');
      expect(result.command!.from, 'e2');
      expect(result.command!.to, 'e4');
    });
  });

  group('Normalización', () {
    test('13. mayúsculas', () {
      final result = parser.parse('De E2 a E4');
      expect(result.command!.from, 'e2');
      expect(result.command!.to, 'e4');
      expect(parser.normalize('De E2 a E4'), 'de e2 a e4');
    });

    test('14. espacios adicionales', () {
      final result = parser.parse('  mueve   el   peón   de  e2   a   e4  ');
      expect(result.command!.from, 'e2');
      expect(result.command!.to, 'e4');
    });

    test('15. puntuación', () {
      final result = parser.parse('¡Mueve el peón de e2 a e4!');
      expect(result.command!.from, 'e2');
      expect(result.command!.to, 'e4');
    });
  });

  group('Errores', () {
    test('16. texto vacío', () {
      final result = parser.parse('   ');
      expect(result.isSuccess, isFalse);
      expect(result.failure!.kind, VoiceParseFailureKind.empty);
      expect(result.failure!.message, VoiceMessages.unidentified);
    });

    test('17. frase sin movimiento', () {
      final result = parser.parse('hola');
      expect(result.failure!.kind, VoiceParseFailureKind.noMove);
      expect(result.failure!.message, VoiceMessages.unidentified);
    });

    test('quiero jugar no ejecuta nada', () {
      final result = parser.parse('quiero jugar');
      expect(result.isSuccess, isFalse);
    });

    test('mueve la pieza sin casillas', () {
      final result = parser.parse('mueve la pieza');
      expect(result.isSuccess, isFalse);
      expect(result.failure!.message, VoiceMessages.unidentified);
    });

    test('18. casilla inválida', () {
      final result = parser.parse('i2 a e4');
      expect(result.failure!.kind, VoiceParseFailureKind.invalidSquare);
    });

    test('e nueve es casilla inválida', () {
      final result = parser.parse('e9 a e4');
      expect(result.failure!.kind, VoiceParseFailureKind.invalidSquare);
    });

    test('19. movimiento incompleto', () {
      final result = parser.parse('mueve e2 a');
      expect(result.isSuccess, isFalse);
      expect(result.failure!.kind, VoiceParseFailureKind.originOnly);
    });

    test('20. origen sin destino', () {
      final result = parser.parse('de e2');
      expect(result.isSuccess, isFalse);
      expect(result.failure!.kind, VoiceParseFailureKind.originOnly);
    });
  });

  group('Piezas', () {
    test('21. peón', () {
      expect(parser.parse('peón de e2 a e4').command!.piece, PieceType.pawn);
    });

    test('22. rey', () {
      expect(parser.parse('rey de e1 a e2').command!.piece, PieceType.king);
    });

    test('23. dama', () {
      expect(parser.parse('dama de d1 a h5').command!.piece, PieceType.queen);
    });

    test('24. torre', () {
      expect(parser.parse('torre de a1 a a4').command!.piece, PieceType.rook);
    });

    test('25. alfil', () {
      expect(parser.parse('alfil de c1 a b2').command!.piece, PieceType.bishop);
    });

    test('26. caballo', () {
      expect(
        parser.parse('caballo de g1 a f3').command!.piece,
        PieceType.knight,
      );
    });

    test('caballito es variante de caballo', () {
      expect(
        parser.parse('caballito de b1 a c3').command!.piece,
        PieceType.knight,
      );
    });
  });

  group('Notación SAN ambigua', () {
    test('e4 solo pide origen y destino', () {
      final result = parser.parse('e4');
      expect(result.isSuccess, isFalse);
      expect(result.failure!.message, VoiceMessages.ambiguous);
    });

    test('Cf3 es SAN ambigua', () {
      final result = parser.parse('Cf3');
      expect(result.failure!.kind, VoiceParseFailureKind.ambiguousSan);
      expect(result.failure!.message, VoiceMessages.ambiguous);
    });

    test('Ab5 es SAN ambigua', () {
      final result = parser.parse('Ab5');
      expect(result.failure!.kind, VoiceParseFailureKind.ambiguousSan);
    });

    test('O-O es enroque corto', () {
      final result = parser.parse('O-O');
      expect(result.isSuccess, isTrue);
      expect(result.command!.type, ParsedCommandType.castleKingside);
    });

    test('O-O-O es enroque largo', () {
      final result = parser.parse('O-O-O');
      expect(result.command!.type, ParsedCommandType.castleQueenside);
    });
  });
}
