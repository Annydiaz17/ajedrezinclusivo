/// Color de una pieza de ajedrez.
enum PieceColor { white, black }

extension PieceColorLabel on PieceColor {
  String get label => switch (this) {
        PieceColor.white => 'blanco',
        PieceColor.black => 'negro',
      };

  String get labelFeminine => switch (this) {
        PieceColor.white => 'blanca',
        PieceColor.black => 'negra',
      };
}

/// Tipo de pieza.
enum PieceType { king, queen, rook, bishop, knight, pawn }

extension PieceTypeLabel on PieceType {
  /// Nombre en español para accesibilidad y UI.
  String get label => switch (this) {
        PieceType.king => 'rey',
        PieceType.queen => 'dama',
        PieceType.rook => 'torre',
        PieceType.bishop => 'alfil',
        PieceType.knight => 'caballo',
        PieceType.pawn => 'peón',
      };
}

/// Pieza de ajedrez (sin reglas).
class ChessPiece {
  const ChessPiece({required this.type, required this.color});

  final PieceType type;
  final PieceColor color;

  /// Figura Unicode para el tablero. El color lo pinta el widget.
  String get figurine => switch (type) {
        PieceType.king => '♚',
        PieceType.queen => '♛',
        PieceType.rook => '♜',
        PieceType.bishop => '♝',
        PieceType.knight => '♞',
        PieceType.pawn => '♟',
      };

  String get accessibilityLabel {
    // Concordancia: dama/torre en femenino; el resto en masculino.
    final colorWord =
        type == PieceType.queen || type == PieceType.rook
            ? color.labelFeminine
            : color.label;
    return '${type.label} $colorWord';
  }

  @override
  bool operator ==(Object other) {
    return other is ChessPiece && other.type == type && other.color == color;
  }

  @override
  int get hashCode => Object.hash(type, color);
}
