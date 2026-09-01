/// Coordenada de casilla en notación algebraica (a1–h8).
class BoardCoord {
  const BoardCoord({required this.file, required this.rank})
      : assert(file >= 0 && file <= 7),
        assert(rank >= 0 && rank <= 7);

  /// Archivo 0=a … 7=h.
  final int file;

  /// Rango 0=1 … 7=8.
  final int rank;

  String get algebraic => '${String.fromCharCode(97 + file)}${rank + 1}';

  /// Fila visual con blancas abajo: 0 = fila 8, 7 = fila 1.
  int get displayRow => 7 - rank;

  int get displayColumn => file;

  static BoardCoord? tryParse(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.length != 2) return null;
    final fileChar = normalized.codeUnitAt(0);
    final rankChar = normalized.codeUnitAt(1);
    if (fileChar < 97 || fileChar > 104) return null;
    if (rankChar < 49 || rankChar > 56) return null;
    return BoardCoord(file: fileChar - 97, rank: rankChar - 49);
  }

  static BoardCoord parse(String value) {
    final coord = tryParse(value);
    if (coord == null) {
      throw FormatException('Coordenada inválida: $value');
    }
    return coord;
  }

  bool get isLightSquare => (file + rank).isOdd;

  @override
  bool operator ==(Object other) {
    return other is BoardCoord && other.file == file && other.rank == rank;
  }

  @override
  int get hashCode => Object.hash(file, rank);

  @override
  String toString() => algebraic;
}

/// Selección visual del tablero (sin ejecutar jugadas).
class BoardSelection {
  const BoardSelection({this.origin, this.destination});

  final BoardCoord? origin;
  final BoardCoord? destination;

  BoardCoord? get selected => destination ?? origin;

  bool get hasOrigin => origin != null;
  bool get hasDestination => destination != null;

  BoardSelection copyWith({
    BoardCoord? origin,
    BoardCoord? destination,
    bool clearDestination = false,
  }) {
    return BoardSelection(
      origin: origin ?? this.origin,
      destination:
          clearDestination ? null : (destination ?? this.destination),
    );
  }
}
