import 'chess_piece.dart';

/// Estado de la partida según el motor.
enum GamePlayStatus {
  inProgress,
  check,
  checkmate,
  stalemate,
  draw,
}

extension GamePlayStatusLabel on GamePlayStatus {
  String label({required PieceColor? sideToMove, required PieceColor? winner}) {
    switch (this) {
      case GamePlayStatus.inProgress:
        return 'En juego';
      case GamePlayStatus.check:
        final side = sideToMove == PieceColor.white ? 'blanco' : 'negro';
        return 'Jaque al rey $side.';
      case GamePlayStatus.checkmate:
        final winnerLabel =
            winner == PieceColor.white ? 'blancas' : 'negras';
        return 'Jaque mate. Ganan las $winnerLabel.';
      case GamePlayStatus.stalemate:
        return 'La partida terminó en tablas por ahogado.';
      case GamePlayStatus.draw:
        return 'La partida terminó en tablas.';
    }
  }
}

enum MoveAttemptResultType {
  success,
  illegal,
  wrongTurn,
  emptyOrigin,
  needsPromotion,
  gameAlreadyOver,
}

class MoveAttemptResult {
  const MoveAttemptResult({
    required this.type,
    this.message = '',
    this.san,
    this.move,
  });

  final MoveAttemptResultType type;
  final String message;
  final String? san;
  final LastMoveInfo? move;

  bool get isSuccess => type == MoveAttemptResultType.success;
  bool get needsPromotion => type == MoveAttemptResultType.needsPromotion;
}

/// Detalle del último movimiento para narración (sin reimplementar reglas).
class LastMoveInfo {
  const LastMoveInfo({
    required this.piece,
    required this.color,
    required this.from,
    required this.to,
    required this.fromComputer,
    this.san,
    this.captured = false,
    this.castleKingside = false,
    this.castleQueenside = false,
    this.promotion,
  });

  final PieceType piece;
  final PieceColor color;
  final String from;
  final String to;
  final bool fromComputer;
  final String? san;
  final bool captured;
  final bool castleKingside;
  final bool castleQueenside;
  final PromotionChoice? promotion;
}

/// Pieza de promoción elegida por el usuario.
enum PromotionChoice { queen, rook, bishop, knight }

extension PromotionChoiceX on PromotionChoice {
  String get label => switch (this) {
        PromotionChoice.queen => 'Dama',
        PromotionChoice.rook => 'Torre',
        PromotionChoice.bishop => 'Alfil',
        PromotionChoice.knight => 'Caballo',
      };

  /// Código que espera chess_controller (`q`, `r`, `b`, `n`).
  String get engineCode => switch (this) {
        PromotionChoice.queen => 'q',
        PromotionChoice.rook => 'r',
        PromotionChoice.bishop => 'b',
        PromotionChoice.knight => 'n',
      };

  PieceType get pieceType => switch (this) {
        PromotionChoice.queen => PieceType.queen,
        PromotionChoice.rook => PieceType.rook,
        PromotionChoice.bishop => PieceType.bishop,
        PromotionChoice.knight => PieceType.knight,
      };
}
