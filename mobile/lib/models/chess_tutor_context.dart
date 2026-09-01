import '../features/chess/services/chess_game_controller.dart';
import '../features/voice/parsers/chess_voice_parser.dart';
import 'board_coord.dart';
import 'chess_piece.dart';
import 'game_play_state.dart';

class ChessTutorLastMove {
  const ChessTutorLastMove({required this.from, required this.to});

  final String from;
  final String to;

  Map<String, dynamic> toJson() => {'from': from, 'to': to};
}

class CandidateMoveFact {
  const CandidateMoveFact({
    required this.from,
    required this.to,
    required this.legal,
  });

  final String from;
  final String to;
  final bool legal;

  Map<String, dynamic> toJson() => {
        'from': from,
        'to': to,
        'legal': legal,
      };
}

class StockfishAnalysisHint {
  const StockfishAnalysisHint({
    this.bestMove,
    this.evaluation,
    this.depth,
  });

  final ChessTutorLastMove? bestMove;
  final double? evaluation;
  final int? depth;

  Map<String, dynamic> toJson() {
    return {
      if (bestMove != null) 'bestMove': bestMove!.toJson(),
      if (evaluation != null) 'evaluation': evaluation,
      if (depth != null) 'depth': depth,
    };
  }
}

class EngineFacts {
  const EngineFacts({
    this.lastMoveLegal,
    this.candidateMove,
    this.stockfish,
  });

  final bool? lastMoveLegal;
  final CandidateMoveFact? candidateMove;
  final StockfishAnalysisHint? stockfish;

  Map<String, dynamic> toJson() {
    return {
      if (lastMoveLegal != null) 'lastMoveLegal': lastMoveLegal,
      if (candidateMove != null) 'candidateMove': candidateMove!.toJson(),
      if (stockfish != null) 'stockfish': stockfish!.toJson(),
    };
  }
}

/// Contexto ajedrecístico enviado al backend. Sin datos personales.
class ChessTutorContext {
  const ChessTutorContext({
    required this.question,
    this.fen,
    this.userColor,
    this.difficulty,
    this.lastMove,
    this.history,
    this.gameStatus,
    this.engineFacts,
  });

  final String question;
  final String? fen;
  final String? userColor;
  final String? difficulty;
  final ChessTutorLastMove? lastMove;
  final List<String>? history;
  final String? gameStatus;
  final EngineFacts? engineFacts;

  static const ChessVoiceParser _parser = ChessVoiceParser();

  factory ChessTutorContext.fromGame({
    required String question,
    required ChessGameController game,
  }) {
    final last = game.lastMove;
    CandidateMoveFact? candidate;
    final parsed = _parser.parse(question);
    if (parsed.isSuccess && parsed.command!.hasFromTo) {
      final from = BoardCoord.tryParse(parsed.command!.from!);
      final to = BoardCoord.tryParse(parsed.command!.to!);
      if (from != null && to != null) {
        candidate = CandidateMoveFact(
          from: from.algebraic,
          to: to.algebraic,
          legal: game.isLegalMove(from, to),
        );
      }
    }

    StockfishAnalysisHint? stockfish;
    if (last != null && last.fromComputer) {
      stockfish = StockfishAnalysisHint(
        bestMove: ChessTutorLastMove(from: last.from, to: last.to),
      );
    }

    return ChessTutorContext(
      question: question.trim(),
      fen: game.fen,
      userColor: game.humanColor == PieceColor.white ? 'white' : 'black',
      difficulty: game.setup.difficulty.name,
      lastMove: last == null
          ? null
          : ChessTutorLastMove(from: last.from, to: last.to),
      history: game.historySan,
      gameStatus: _statusOf(game.status),
      engineFacts: EngineFacts(
        lastMoveLegal: last != null,
        candidateMove: candidate,
        stockfish: stockfish,
      ),
    );
  }

  static String _statusOf(GamePlayStatus status) {
    return switch (status) {
      GamePlayStatus.inProgress => 'playing',
      GamePlayStatus.check => 'check',
      GamePlayStatus.checkmate => 'checkmate',
      GamePlayStatus.stalemate => 'stalemate',
      GamePlayStatus.draw => 'draw',
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'question': question,
      if (fen != null) 'fen': fen,
      if (userColor != null) 'userColor': userColor,
      if (difficulty != null) 'difficulty': difficulty,
      if (lastMove != null) 'lastMove': lastMove!.toJson(),
      if (history != null) 'history': history,
      if (gameStatus != null) 'gameStatus': gameStatus,
      if (engineFacts != null) 'engineFacts': engineFacts!.toJson(),
    };
  }
}
