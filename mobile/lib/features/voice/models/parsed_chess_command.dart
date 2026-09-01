import '../../../models/chess_piece.dart';
import '../../../models/game_play_state.dart';

/// Intención de movimiento reconocida por voz. No implica legalidad.
enum ParsedCommandType {
  move,
  castleKingside,
  castleQueenside,
}

class ParsedChessCommand {
  const ParsedChessCommand({
    required this.type,
    this.from,
    this.to,
    this.piece,
    this.promotion,
    this.rawText = '',
    this.confidence,
  });

  final ParsedCommandType type;
  final String? from;
  final String? to;
  final PieceType? piece;
  final PromotionChoice? promotion;
  final String rawText;
  final double? confidence;

  bool get hasFromTo => from != null && to != null;

  String get spokenDescription {
    if (type == ParsedCommandType.castleKingside) {
      return 'enroque corto';
    }
    if (type == ParsedCommandType.castleQueenside) {
      return 'enroque largo';
    }
    final origin = from ?? '';
    final dest = to ?? '';
    if (piece != null) {
      return '${piece!.label} de $origin a $dest';
    }
    return '$origin a $dest';
  }
}

enum VoiceParseFailureKind {
  empty,
  noMove,
  invalidSquare,
  incomplete,
  originOnly,
  ambiguousSan,
}

class VoiceParseFailure {
  const VoiceParseFailure({required this.kind, required this.message});

  final VoiceParseFailureKind kind;
  final String message;
}

class VoiceParseResult {
  const VoiceParseResult.success(this.command) : failure = null;

  const VoiceParseResult.failure(this.failure) : command = null;

  final ParsedChessCommand? command;
  final VoiceParseFailure? failure;

  bool get isSuccess => command != null;
}
