import '../../../models/chess_board_position.dart';
import '../../../models/chess_piece.dart';

/// Convierte el campo de piezas de un FEN en una posición visual.
/// No aplica reglas de ajedrez ni usa ChessGameController.
class LessonPositionParser {
  const LessonPositionParser();

  static const Map<String, PieceType> _types = {
    'k': PieceType.king,
    'q': PieceType.queen,
    'r': PieceType.rook,
    'b': PieceType.bishop,
    'n': PieceType.knight,
    'p': PieceType.pawn,
  };

  ChessBoardPosition? tryParse(String? fen) {
    if (fen == null) return null;
    final placement = fen.trim().split(RegExp(r'\s+')).first;
    if (placement.isEmpty) return null;
    final ranks = placement.split('/');
    if (ranks.length != 8) return null;

    final squares = <String, ChessPiece?>{};
    for (var rankIndex = 0; rankIndex < 8; rankIndex++) {
      final rank = 8 - rankIndex;
      var file = 0;
      for (final rune in ranks[rankIndex].runes) {
        final char = String.fromCharCode(rune);
        final empty = int.tryParse(char);
        if (empty != null) {
          file += empty;
          continue;
        }
        final type = _types[char.toLowerCase()];
        if (type == null || file > 7) return null;
        final algebraic = '${String.fromCharCode(97 + file)}$rank';
        squares[algebraic] = ChessPiece(
          type: type,
          color: char == char.toUpperCase() ? PieceColor.white : PieceColor.black,
        );
        file += 1;
      }
      if (file != 8) return null;
    }
    return ChessBoardPosition.fromMap(squares);
  }
}
