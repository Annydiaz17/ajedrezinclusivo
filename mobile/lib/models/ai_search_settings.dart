import 'game_setup.dart';

/// Parámetros UCI de búsqueda para móviles (profundidad + tope de tiempo).
class AiSearchSettings {
  const AiSearchSettings({
    required this.depth,
    required this.moveTimeMs,
  });

  final int depth;
  final int moveTimeMs;

  String get goCommand => 'go depth $depth movetime $moveTimeMs';

  static AiSearchSettings forDifficulty(DifficultyLevel level) {
    return switch (level) {
      DifficultyLevel.beginner =>
        const AiSearchSettings(depth: 2, moveTimeMs: 250),
      DifficultyLevel.easy =>
        const AiSearchSettings(depth: 5, moveTimeMs: 400),
      DifficultyLevel.intermediate =>
        const AiSearchSettings(depth: 8, moveTimeMs: 700),
      DifficultyLevel.advanced =>
        const AiSearchSettings(depth: 12, moveTimeMs: 1200),
    };
  }
}
