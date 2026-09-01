import 'board_coord.dart';
import 'chess_piece.dart';

/// Tablero 8×8 derivado del estado del motor (o posición estática).
class ChessBoardPosition {
  ChessBoardPosition(Map<BoardCoord, ChessPiece?> squares)
      : _squares = {
          for (var file = 0; file < 8; file++)
            for (var rank = 0; rank < 8; rank++)
              BoardCoord(file: file, rank: rank):
                  squares[BoardCoord(file: file, rank: rank)],
        };

  final Map<BoardCoord, ChessPiece?> _squares;

  ChessPiece? pieceAt(BoardCoord coord) => _squares[coord];

  ChessPiece? pieceAtAlgebraic(String algebraic) {
    final coord = BoardCoord.tryParse(algebraic);
    if (coord == null) return null;
    return pieceAt(coord);
  }

  Iterable<MapEntry<BoardCoord, ChessPiece?>> get entries => _squares.entries;

  List<ChessPiece> get allPieces {
    return _squares.values.whereType<ChessPiece>().toList(growable: false);
  }

  int countPieces(PieceColor color) {
    return allPieces.where((piece) => piece.color == color).length;
  }

  /// Posición inicial estándar (útil para UI/tests sin motor).
  factory ChessBoardPosition.initial() {
    final squares = <BoardCoord, ChessPiece?>{};

    void place(int file, int rank, PieceType type, PieceColor color) {
      squares[BoardCoord(file: file, rank: rank)] =
          ChessPiece(type: type, color: color);
    }

    const backRank = [
      PieceType.rook,
      PieceType.knight,
      PieceType.bishop,
      PieceType.queen,
      PieceType.king,
      PieceType.bishop,
      PieceType.knight,
      PieceType.rook,
    ];

    for (var file = 0; file < 8; file++) {
      place(file, 0, backRank[file], PieceColor.white);
      place(file, 1, PieceType.pawn, PieceColor.white);
      place(file, 6, PieceType.pawn, PieceColor.black);
      place(file, 7, backRank[file], PieceColor.black);
    }

    return ChessBoardPosition(squares);
  }

  /// Construye la posición a partir de un mapa algebraico → pieza.
  factory ChessBoardPosition.fromMap(Map<String, ChessPiece?> piecesBySquare) {
    final squares = <BoardCoord, ChessPiece?>{};
    for (var file = 0; file < 8; file++) {
      for (var rank = 0; rank < 8; rank++) {
        final coord = BoardCoord(file: file, rank: rank);
        squares[coord] = piecesBySquare[coord.algebraic];
      }
    }
    return ChessBoardPosition(squares);
  }
}
