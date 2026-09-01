import '../../../models/chess_piece.dart';
import '../../../models/game_play_state.dart';

/// Frases de narración en español, sin abreviaturas.
class MoveNarration {
  const MoveNarration._();

  static String describe(LastMoveInfo move) {
    if (move.castleKingside) return 'enroque corto';
    if (move.castleQueenside) return 'enroque largo';
    if (move.promotion != null) {
      return 'peón promocionado a ${move.promotion!.label.toLowerCase()}';
    }
    if (move.captured) {
      return '${move.piece.label} captura en ${move.to}';
    }
    return '${move.piece.label} de ${move.from} a ${move.to}';
  }

  static String sentence(String phrase) {
    final trimmed = phrase.trim();
    if (trimmed.isEmpty) return trimmed;
    return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}.';
  }

  static String userMove(LastMoveInfo move) {
    return 'Movimiento realizado. ${sentence(describe(move))}';
  }

  static String computerMove(LastMoveInfo move) {
    if (move.castleKingside || move.castleQueenside) {
      return 'La computadora hace ${describe(move)}.';
    }
    return 'La computadora mueve ${describe(move)}.';
  }

  static String check(PieceColor sideToMove) {
    final side = sideToMove == PieceColor.white ? 'blanco' : 'negro';
    return 'Jaque al rey $side.';
  }

  static String checkmate({required bool? humanWon}) {
    if (humanWon == true) return 'Jaque mate. Has ganado.';
    if (humanWon == false) return 'Jaque mate. Gana la computadora.';
    return 'Jaque mate.';
  }

  static const draw = 'La partida terminó en tablas.';
  static const illegal = 'Ese movimiento no es válido.';
  static const promotionPrompt = 'Selecciona la pieza para promocionar.';
  static const yourTurn = 'Es tu turno.';
  static const computerThinking = 'La computadora está pensando.';
  static const computerOpens = 'La computadora realiza el primer movimiento.';

  static String matchStart({
    required PieceColor humanColor,
    required bool hasComputerOpponent,
  }) {
    if (!hasComputerOpponent) {
      return 'Comienza la partida. Turno de las blancas.';
    }
    final side =
        humanColor == PieceColor.white ? 'blancas' : 'negras';
    return 'Comienza la partida. Tú juegas con las piezas $side.';
  }
}
