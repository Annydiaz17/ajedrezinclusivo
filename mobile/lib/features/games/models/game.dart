import '../../../models/chess_piece.dart';
import '../../../models/game_setup.dart';
import 'game_move.dart';

const startingFen =
    'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

enum GameStatus { active, finished, abandoned }

enum GameResult { whiteWin, blackWin, draw }

class Game {
  const Game({
    required this.id,
    required this.status,
    required this.playerColor,
    required this.difficulty,
    required this.initialFen,
    required this.currentFen,
    required this.moveCount,
    required this.createdAt,
    required this.updatedAt,
    required this.startedAt,
    this.result,
    this.finalFen,
    this.finishedAt,
    this.moves = const [],
  });

  final String id;
  final GameStatus status;
  final PieceColor playerColor;
  final DifficultyLevel difficulty;
  final GameResult? result;
  final String initialFen;
  final String currentFen;
  final String? finalFen;
  final int moveCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final List<GameMove> moves;

  bool get isActive => status == GameStatus.active;

  String get playerColorLabel =>
      playerColor == PieceColor.white ? 'Blancas' : 'Negras';

  String get statusLabel => switch (status) {
        GameStatus.active => 'En juego',
        GameStatus.finished => 'Terminada',
        GameStatus.abandoned => 'Abandonada',
      };

  String get resultLabel => switch (result) {
        GameResult.whiteWin => 'Ganan las blancas',
        GameResult.blackWin => 'Ganan las negras',
        GameResult.draw => 'Tablas',
        null => 'Sin resultado',
      };

  /// Resultado desde el punto de vista del jugador.
  String get outcomeLabel {
    if (result == null) return 'Sin resultado';
    if (result == GameResult.draw) return 'Tablas';
    final userWon = (result == GameResult.whiteWin &&
            playerColor == PieceColor.white) ||
        (result == GameResult.blackWin && playerColor == PieceColor.black);
    return userWon ? 'Victoria' : 'Derrota';
  }

  bool get canContinue => status == GameStatus.active;

  String get formattedDate => _formatDate(updatedAt);

  List<String> get historySan =>
      moves.map((move) => move.san).toList(growable: false);

  GameSetup toResumeSetup() {
    return GameSetup(
      color: playerColor == PieceColor.white
          ? PieceColorChoice.white
          : PieceColorChoice.black,
      difficulty: difficulty,
      remoteGameId: id,
      resumeFen: currentFen,
      resumeHistorySan: historySan,
    );
  }

  factory Game.fromJson(Map<String, dynamic> json) {
    final movesRaw = json['moves'];
    return Game(
      id: json['id'] as String? ?? '',
      status: gameStatusFromApi(json['status'] as String?),
      playerColor: playerColorFromApi(json['playerColor'] as String?),
      difficulty: difficultyFromApi(json['difficulty'] as String?),
      result: gameResultFromApi(json['result'] as String?),
      initialFen: json['initialFen'] as String? ?? startingFen,
      currentFen: json['currentFen'] as String? ?? startingFen,
      finalFen: json['finalFen'] as String?,
      moveCount: (json['moveCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      startedAt: DateTime.parse(json['startedAt'] as String),
      finishedAt: json['finishedAt'] is String
          ? DateTime.parse(json['finishedAt'] as String)
          : null,
      moves: movesRaw is List
          ? movesRaw
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (item) => GameMove.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList(growable: false)
          : const [],
    );
  }
}

GameStatus gameStatusFromApi(String? value) {
  return switch (value?.toUpperCase()) {
    'FINISHED' => GameStatus.finished,
    'ABANDONED' => GameStatus.abandoned,
    _ => GameStatus.active,
  };
}

String gameStatusToApi(GameStatus status) => switch (status) {
      GameStatus.active => 'ACTIVE',
      GameStatus.finished => 'FINISHED',
      GameStatus.abandoned => 'ABANDONED',
    };

PieceColor playerColorFromApi(String? value) {
  return value?.toUpperCase() == 'BLACK' ? PieceColor.black : PieceColor.white;
}

String playerColorToApi(PieceColor color) =>
    color == PieceColor.white ? 'WHITE' : 'BLACK';

DifficultyLevel difficultyFromApi(String? value) {
  return switch (value?.toUpperCase()) {
    'EASY' => DifficultyLevel.easy,
    'INTERMEDIATE' => DifficultyLevel.intermediate,
    'ADVANCED' => DifficultyLevel.advanced,
    _ => DifficultyLevel.beginner,
  };
}

String difficultyToApi(DifficultyLevel level) => switch (level) {
      DifficultyLevel.beginner => 'BEGINNER',
      DifficultyLevel.easy => 'EASY',
      DifficultyLevel.intermediate => 'INTERMEDIATE',
      DifficultyLevel.advanced => 'ADVANCED',
    };

GameResult? gameResultFromApi(String? value) {
  return switch (value?.toUpperCase()) {
    'WHITE_WIN' => GameResult.whiteWin,
    'BLACK_WIN' => GameResult.blackWin,
    'DRAW' => GameResult.draw,
    _ => null,
  };
}

String gameResultToApi(GameResult result) => switch (result) {
      GameResult.whiteWin => 'WHITE_WIN',
      GameResult.blackWin => 'BLACK_WIN',
      GameResult.draw => 'DRAW',
    };

String _formatDate(DateTime value) {
  final local = value.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day/$month/${local.year}';
}
