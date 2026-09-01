import '../../../models/chess_piece.dart';
import '../models/learning_lesson_step.dart';
import '../services/lesson_position_parser.dart';

/// Texto hablable de un paso. No incluye IDs, slug, FEN ni JSON.
class LessonNarration {
  LessonNarration._();

  static final _fenLike = RegExp(
    r'\b[rnbqkpRNBQKP1-8]{1,8}(?:/[rnbqkpRNBQKP1-8]{1,8}){7}\b',
  );
  static final _square = RegExp(r'\b([a-h][1-8])\b', caseSensitive: false);

  static const _pieceNames = <String, PieceType>{
    'caballo': PieceType.knight,
    'caballos': PieceType.knight,
    'rey': PieceType.king,
    'reyes': PieceType.king,
    'dama': PieceType.queen,
    'damas': PieceType.queen,
    'reina': PieceType.queen,
    'reinas': PieceType.queen,
    'torre': PieceType.rook,
    'torres': PieceType.rook,
    'alfil': PieceType.bishop,
    'alfiles': PieceType.bishop,
    'peon': PieceType.pawn,
    'peón': PieceType.pawn,
    'peones': PieceType.pawn,
  };

  static String build({
    required String lessonTitle,
    required LearningLessonStep step,
    required int stepNumber,
  }) {
    final parts = <String>[];
    _append(parts, lessonTitle);
    _append(parts, 'Paso $stepNumber.');
    _append(parts, step.title);
    if (step.instruction.isNotEmpty &&
        !_alreadySaid(parts, step.instruction)) {
      _append(parts, step.instruction);
    }
    if (step.content.isNotEmpty && !_alreadySaid(parts, step.content)) {
      _append(parts, step.content);
    }
    final explanation = step.explanation?.trim() ?? '';
    if (explanation.isNotEmpty && !_alreadySaid(parts, explanation)) {
      _append(parts, explanation);
    }
    final board = describeBoard(step: step, lessonTitle: lessonTitle);
    if (board != null) {
      _append(parts, board);
    }
    return withoutFen(parts.join(' '));
  }

  /// Descripción humana de la posición. Null si no aporta información útil.
  static String? describeBoard({
    required LearningLessonStep step,
    required String lessonTitle,
  }) {
    final fen = step.positionFen;
    if (fen == null || fen.trim().isEmpty) return null;
    final position = const LessonPositionParser().tryParse(fen);
    if (position == null) return null;

    final haystack =
        '$lessonTitle ${step.title} ${step.instruction} ${step.content} ${step.explanation ?? ''}';
    final mentionedSquares = _squaresIn(haystack);
    final mentionedTypes = _typesIn(haystack);
    final expected = step.expectedFrom?.trim().toLowerCase();
    if (expected != null && expected.isNotEmpty) {
      mentionedSquares.add(expected);
    }

    final occupied = <({String square, ChessPiece piece})>[];
    for (final entry in position.entries) {
      final piece = entry.value;
      if (piece == null) continue;
      occupied.add((square: entry.key.algebraic, piece: piece));
    }
    if (occupied.isEmpty) return null;

    occupied.sort((a, b) => a.square.compareTo(b.square));

    final focus = <({String square, ChessPiece piece})>[];
    final seed = <ChessPiece>[];

    for (final item in occupied) {
      if (mentionedSquares.contains(item.square)) {
        focus.add(item);
        seed.add(item.piece);
      }
    }

    if (seed.isEmpty && mentionedTypes.isNotEmpty) {
      for (final item in occupied) {
        if (mentionedTypes.contains(item.piece.type)) {
          focus.add(item);
          seed.add(item.piece);
        }
      }
    } else if (seed.isNotEmpty) {
      for (final item in occupied) {
        final matchesSeed = seed.any(
          (piece) =>
              piece.type == item.piece.type && piece.color == item.piece.color,
        );
        if (matchesSeed && !focus.any((other) => other.square == item.square)) {
          focus.add(item);
        }
      }
    }

    var chosen = focus;
    if (chosen.isEmpty && occupied.length <= 6) {
      chosen = occupied;
    }
    if (chosen.isEmpty) return null;
    if (chosen.length > 6) {
      chosen = chosen.take(6).toList(growable: false);
    }
    chosen.sort((a, b) => a.square.compareTo(b.square));
    return 'En el tablero puedes ver ${_listPieces(chosen)}.';
  }

  static void _append(List<String> parts, String raw) {
    var text = raw.trim();
    if (text.isEmpty) return;
    if (!RegExp(r'[.!?…]$').hasMatch(text)) {
      text = '$text.';
    }
    parts.add(text);
  }

  static bool _alreadySaid(List<String> parts, String candidate) {
    final normalized = _normalize(candidate);
    if (normalized.isEmpty) return true;
    return parts.any((part) => _normalize(part) == normalized);
  }

  static String _normalize(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[.!?…]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  static String withoutFen(String text) {
    return text.replaceAll(_fenLike, ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static Set<String> _squaresIn(String text) {
    return _square
        .allMatches(text.toLowerCase())
        .map((match) => match.group(1)!)
        .toSet();
  }

  static Set<PieceType> _typesIn(String text) {
    final lower = text.toLowerCase();
    final types = <PieceType>{};
    for (final entry in _pieceNames.entries) {
      if (RegExp('(?:^|\\s)${RegExp.escape(entry.key)}(?:\\s|\$|[.,;:!?])')
          .hasMatch(lower)) {
        types.add(entry.value);
      }
    }
    return types;
  }

  static String _listPieces(List<({String square, ChessPiece piece})> items) {
    final buffer = StringBuffer();
    ChessPiece? previous;
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final sameAsPrevious = previous != null &&
          previous.type == item.piece.type &&
          previous.color == item.piece.color;
      if (i > 0) buffer.write(' y ');
      if (sameAsPrevious) {
        buffer.write(_otro(item.piece));
        buffer.write(' en ${item.square}');
      } else {
        buffer.write(_indefinite(item.piece));
        buffer.write(' ${item.piece.accessibilityLabel} en ${item.square}');
      }
      previous = item.piece;
    }
    return buffer.toString();
  }

  static bool _isFeminine(ChessPiece piece) {
    return piece.type == PieceType.queen || piece.type == PieceType.rook;
  }

  static String _indefinite(ChessPiece piece) =>
      _isFeminine(piece) ? 'una' : 'un';

  static String _otro(ChessPiece piece) => _isFeminine(piece) ? 'otra' : 'otro';
}
