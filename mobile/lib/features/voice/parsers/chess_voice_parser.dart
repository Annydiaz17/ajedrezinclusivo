import '../../../models/board_coord.dart';
import '../../../models/chess_piece.dart';
import '../../../models/game_play_state.dart';
import '../models/parsed_chess_command.dart';
import '../voice_messages.dart';

/// Parser local y determinista de comandos de ajedrez hablados en español.
///
/// No conoce las reglas ni consulta Internet. Solo interpreta la intención
/// (origen/destino). La legalidad la decide `chess_controller`.
class ChessVoiceParser {
  const ChessVoiceParser();

  /// Archivo algebraico a partir de letras y formas habladas.
  static const Map<String, String> fileWords = {
    'a': 'a',
    'b': 'b',
    'be': 'b',
    'c': 'c',
    'ce': 'c',
    'd': 'd',
    'de': 'd',
    'e': 'e',
    'f': 'f',
    'efe': 'f',
    'g': 'g',
    'ge': 'g',
    'h': 'h',
    'hache': 'h',
  };

  /// Rango 1–8 a partir de dígitos y palabras.
  static const Map<String, String> rankWords = {
    'uno': '1',
    'un': '1',
    '1': '1',
    'dos': '2',
    '2': '2',
    'tres': '3',
    '3': '3',
    'cuatro': '4',
    '4': '4',
    'cinco': '5',
    '5': '5',
    'seis': '6',
    '6': '6',
    'siete': '7',
    '7': '7',
    'ocho': '8',
    '8': '8',
  };

  static const Map<String, PieceType> pieceWords = {
    'peon': PieceType.pawn,
    'peones': PieceType.pawn,
    'rey': PieceType.king,
    'dama': PieceType.queen,
    'reina': PieceType.queen,
    'torre': PieceType.rook,
    'alfil': PieceType.bishop,
    'caballo': PieceType.knight,
    'caballito': PieceType.knight,
  };

  static const Map<String, PromotionChoice> promotionWords = {
    'dama': PromotionChoice.queen,
    'reina': PromotionChoice.queen,
    'torre': PromotionChoice.rook,
    'alfil': PromotionChoice.bishop,
    'caballo': PromotionChoice.knight,
    'caballito': PromotionChoice.knight,
  };

  static final RegExp _validSquare = RegExp(r'\b[a-h][1-8]\b');
  static final RegExp _maybeSquare = RegExp(r'\b[a-z][0-9]\b');
  static final RegExp _sanPieceMove = RegExp(
    r'^(?:[catdrnbrqk])(?:x)?[a-h][1-8](?:[+#])?$',
  );

  VoiceParseResult parse(String raw, {double? confidence}) {
    final normalized = normalize(raw);
    if (normalized.isEmpty) {
      return VoiceParseResult.failure(
        const VoiceParseFailure(
          kind: VoiceParseFailureKind.empty,
          message: VoiceMessages.unidentified,
        ),
      );
    }

    final collapsed = collapseSpokenSquares(normalized);
    final compact = collapsed.replaceAll(' ', '');

    final castle = _parseCastle(collapsed, compact, raw, confidence);
    if (castle != null) return VoiceParseResult.success(castle);

    if (_looksLikeAmbiguousSan(collapsed, compact)) {
      return VoiceParseResult.failure(
        const VoiceParseFailure(
          kind: VoiceParseFailureKind.ambiguousSan,
          message: VoiceMessages.ambiguous,
        ),
      );
    }

    if (_hasInvalidSquare(collapsed)) {
      return VoiceParseResult.failure(
        const VoiceParseFailure(
          kind: VoiceParseFailureKind.invalidSquare,
          message: VoiceMessages.unidentified,
        ),
      );
    }

    final squares = extractSquares(collapsed);
    final piece = _extractPiece(collapsed);
    final promotion = _extractPromotion(collapsed, squares);

    if (squares.length >= 3) {
      return VoiceParseResult.failure(
        const VoiceParseFailure(
          kind: VoiceParseFailureKind.ambiguousSan,
          message: VoiceMessages.ambiguous,
        ),
      );
    }

    if (squares.length == 2) {
      return VoiceParseResult.success(
        ParsedChessCommand(
          type: ParsedCommandType.move,
          from: squares[0],
          to: squares[1],
          piece: piece,
          promotion: promotion,
          rawText: raw,
          confidence: confidence,
        ),
      );
    }

    if (squares.length == 1) {
      final loneSquare = compact == squares.first;
      return VoiceParseResult.failure(
        VoiceParseFailure(
          kind: loneSquare
              ? VoiceParseFailureKind.ambiguousSan
              : VoiceParseFailureKind.originOnly,
          message: loneSquare
              ? VoiceMessages.ambiguous
              : VoiceMessages.unidentified,
        ),
      );
    }

    return VoiceParseResult.failure(
      const VoiceParseFailure(
        kind: VoiceParseFailureKind.noMove,
        message: VoiceMessages.unidentified,
      ),
    );
  }

  /// Normaliza mayúsculas, acentos, puntuación y espacios.
  String normalize(String input) {
    var text = input.trim().toLowerCase();
    text = _stripDiacritics(text);
    text = text.replaceAll(RegExp(r'[.,;:!?¡¿"“”«»()[\]{}]'), ' ');
    text = text.replaceAll(RegExp(r'\s*-\s*'), '-');
    text = text.replaceAll(RegExp(r'\s+'), ' ');
    return text.trim();
  }

  /// Convierte formas habladas (`e dos`) a algebraico (`e2`).
  String collapseSpokenSquares(String normalized) {
    const file = r'(a|b|be|c|ce|d|de|e|f|efe|g|ge|h|hache)';
    const rank = r'(uno|un|dos|tres|cuatro|cinco|seis|siete|ocho|[1-8])';
    final pattern = RegExp('\\b$file\\s+$rank\\b');
    return normalized.replaceAllMapped(pattern, (match) {
      final fileLetter = fileWords[match.group(1)!]!;
      final rankDigit = rankWords[match.group(2)!]!;
      return '$fileLetter$rankDigit';
    });
  }

  /// Interpreta una casilla suelta (`e dos` → `e2`).
  String? parseSquare(String input) {
    final collapsed = collapseSpokenSquares(normalize(input));
    final squares = extractSquares(collapsed);
    if (squares.length == 1) return squares.first;
    return BoardCoord.tryParse(collapsed)?.algebraic;
  }

  List<String> extractSquares(String collapsed) {
    return _validSquare.allMatches(collapsed).map((m) => m.group(0)!).toList();
  }

  ParsedChessCommand? _parseCastle(
    String collapsed,
    String compact,
    String raw,
    double? confidence,
  ) {
    final queenside = {
      'o-o-o',
      '0-0-0',
      'ooo',
      '000',
      'enroquelargo',
      'enroque-largo',
    };
    final kingside = {
      'o-o',
      '0-0',
      'oo',
      '00',
      'enroquecorto',
      'enroque-corto',
    };

    final spaced = collapsed.replaceAll('-', ' ');
    if (spaced.contains('enroque largo') || queenside.contains(compact)) {
      return ParsedChessCommand(
        type: ParsedCommandType.castleQueenside,
        rawText: raw,
        confidence: confidence,
      );
    }
    if (spaced.contains('enroque corto') || kingside.contains(compact)) {
      return ParsedChessCommand(
        type: ParsedCommandType.castleKingside,
        rawText: raw,
        confidence: confidence,
      );
    }
    return null;
  }

  bool _looksLikeAmbiguousSan(String collapsed, String compact) {
    if (extractSquares(collapsed).length >= 2) return false;
    if (_sanPieceMove.hasMatch(compact)) return true;
    return false;
  }

  bool _hasInvalidSquare(String collapsed) {
    for (final match in _maybeSquare.allMatches(collapsed)) {
      final token = match.group(0)!;
      if (BoardCoord.tryParse(token) == null) return true;
    }
    const file = r'(a|b|be|c|ce|d|de|e|f|efe|g|ge|h|hache|[a-z])';
    const badRank = r'(cero|nueve|diez|[09]|1[0-9])';
    if (RegExp('\\b$file\\s+$badRank\\b').hasMatch(collapsed)) {
      return true;
    }
    if (RegExp(
      r'\b[i-z]\s+(uno|un|dos|tres|cuatro|cinco|seis|siete|ocho|[1-8])\b',
    ).hasMatch(collapsed)) {
      return true;
    }
    return false;
  }

  PieceType? _extractPiece(String collapsed) {
    final tokens = collapsed.split(RegExp(r'[\s-]+'));
    for (final token in tokens) {
      final piece = pieceWords[token];
      if (piece != null) return piece;
    }
    return null;
  }

  PromotionChoice? _extractPromotion(String collapsed, List<String> squares) {
    if (squares.length < 2) return null;
    final dest = squares[1];
    final destIndex = collapsed.lastIndexOf(dest);
    if (destIndex < 0) return null;
    final after = collapsed.substring(destIndex + dest.length);
    final tokens = after.split(RegExp(r'[\s-]+')).where((t) => t.isNotEmpty);
    for (final token in tokens) {
      final promo = promotionWords[token];
      if (promo != null) return promo;
    }
    return null;
  }

  String _stripDiacritics(String input) {
    const from = 'áàäâéèëêíìïîóòöôúùüûñÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑ';
    const to = 'aaaaeeeeiiiioooouuuunAAAAEEEEIIIIOOOOUUUUN';
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final index = from.indexOf(char);
      buffer.write(index >= 0 ? to[index] : char);
    }
    return buffer.toString();
  }
}
