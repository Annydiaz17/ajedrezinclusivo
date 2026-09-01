/// Preferencias locales de una partida (aún sin motor de ajedrez).
enum PieceColorChoice { white, black, random }

extension PieceColorChoiceX on PieceColorChoice {
  String get label => switch (this) {
        PieceColorChoice.white => 'Blancas',
        PieceColorChoice.black => 'Negras',
        PieceColorChoice.random => 'Aleatorio',
      };
}

enum DifficultyLevel { beginner, easy, intermediate, advanced }

extension DifficultyLevelX on DifficultyLevel {
  String get label => switch (this) {
        DifficultyLevel.beginner => 'Principiante',
        DifficultyLevel.easy => 'Fácil',
        DifficultyLevel.intermediate => 'Intermedio',
        DifficultyLevel.advanced => 'Avanzado',
      };
}

class GameSetup {
  const GameSetup({
    required this.color,
    required this.difficulty,
    this.remoteGameId,
    this.resumeFen,
    this.resumeHistorySan = const [],
  });

  final PieceColorChoice color;
  final DifficultyLevel difficulty;

  /// Id de la partida remota. Null en invitado o si aún no se creó.
  final String? remoteGameId;

  /// FEN actual para reanudar. No usar solo el FEN inicial.
  final String? resumeFen;

  final List<String> resumeHistorySan;

  bool get isResume => resumeFen != null && resumeFen!.isNotEmpty;

  factory GameSetup.defaults() {
    return const GameSetup(
      color: PieceColorChoice.white,
      difficulty: DifficultyLevel.beginner,
    );
  }
}
