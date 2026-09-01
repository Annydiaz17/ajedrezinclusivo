import '../../../models/game_play_state.dart';

/// Movimiento UCI (`e2e4`, `e7e8q`) extraído de una línea `bestmove`.
class UciBestMove {
  const UciBestMove({
    required this.from,
    required this.to,
    this.promotion,
  });

  final String from;
  final String to;
  final PromotionChoice? promotion;

  /// Interpreta `bestmove e7e5` o `bestmove e7e8q ponder ...`.
  static UciBestMove? tryParse(String line) {
    final trimmed = line.trim();
    if (!trimmed.startsWith('bestmove')) {
      return null;
    }
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length < 2) {
      return null;
    }
    final token = parts[1].toLowerCase();
    if (token == '(none)' || token == 'none') {
      return null;
    }
    if (token.length != 4 && token.length != 5) {
      return null;
    }
    final from = token.substring(0, 2);
    final to = token.substring(2, 4);
    if (!_isSquare(from) || !_isSquare(to)) {
      return null;
    }
    PromotionChoice? promotion;
    if (token.length == 5) {
      promotion = switch (token[4]) {
        'q' => PromotionChoice.queen,
        'r' => PromotionChoice.rook,
        'b' => PromotionChoice.bishop,
        'n' => PromotionChoice.knight,
        _ => null,
      };
      if (promotion == null) {
        return null;
      }
    }
    return UciBestMove(from: from, to: to, promotion: promotion);
  }

  static bool _isSquare(String value) {
    if (value.length != 2) return false;
    final file = value.codeUnitAt(0);
    final rank = value.codeUnitAt(1);
    return file >= 97 && file <= 104 && rank >= 49 && rank <= 56;
  }
}
