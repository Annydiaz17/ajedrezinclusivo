/// Movimiento persistido de una partida (respuesta de Express).
class GameMove {
  const GameMove({
    required this.id,
    required this.gameId,
    required this.ply,
    required this.moveNumber,
    required this.color,
    required this.from,
    required this.to,
    required this.san,
    required this.uci,
    required this.fenAfter,
    required this.createdAt,
    this.capturedPiece,
    this.promotion,
    this.isCheck,
    this.isCheckmate,
  });

  final String id;
  final String gameId;
  final int ply;
  final int moveNumber;
  final String color;
  final String from;
  final String to;
  final String san;
  final String uci;
  final String fenAfter;
  final DateTime createdAt;
  final String? capturedPiece;
  final String? promotion;
  final bool? isCheck;
  final bool? isCheckmate;

  factory GameMove.fromJson(Map<String, dynamic> json) {
    return GameMove(
      id: json['id'] as String? ?? '',
      gameId: json['gameId'] as String? ?? '',
      ply: (json['ply'] as num?)?.toInt() ?? 0,
      moveNumber: (json['moveNumber'] as num?)?.toInt() ?? 0,
      color: json['color'] as String? ?? '',
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      san: json['san'] as String? ?? '',
      uci: json['uci'] as String? ?? '',
      fenAfter: json['fenAfter'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      capturedPiece: json['capturedPiece'] as String?,
      promotion: json['promotion'] as String?,
      isCheck: json['isCheck'] as bool?,
      isCheckmate: json['isCheckmate'] as bool?,
    );
  }
}
