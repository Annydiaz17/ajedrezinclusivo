/// Tipos iniciales del dominio.
/// Preparados para fases posteriores; aún sin persistencia ni lógica de juego.
library;

class User {
  const User({
    required this.id,
    required this.displayName,
    required this.createdAt,
  });

  final String id;
  final String displayName;
  final DateTime createdAt;
}

enum GameStatus { pending, active, finished }

class Game {
  const Game({
    required this.id,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final GameStatus status;
  final DateTime createdAt;
}

class Move {
  const Move({
    required this.id,
    required this.gameId,
    required this.san,
    required this.from,
    required this.to,
    required this.playedAt,
  });

  final String id;
  final String gameId;
  final String san;
  final String from;
  final String to;
  final DateTime playedAt;
}

class AccessibilitySettings {
  const AccessibilitySettings({
    this.speechRate,
    this.speechPitch,
    required this.announceMoves,
    required this.highContrast,
    required this.largeText,
  });

  final double? speechRate;
  final double? speechPitch;
  final bool announceMoves;
  final bool highContrast;
  final bool largeText;
}
