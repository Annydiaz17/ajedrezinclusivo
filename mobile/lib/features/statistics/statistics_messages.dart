/// Textos de estadísticas de partidas. Preparados para TTS.
class StatisticsMessages {
  StatisticsMessages._();

  static const title = 'Mis estadísticas';
  static const subtitle = 'Resumen de tus partidas terminadas contra Stockfish.';
  static const loading = 'Cargando estadísticas...';
  static const emptyTitle = 'Aún no tienes estadísticas';
  static const emptyBody =
      'Juega tu primera partida para comenzar a generar estadísticas.';
  static const play = 'Jugar una partida';
  static const loadError = 'No pudimos cargar tus estadísticas.';
  static const retryHint = 'Inténtalo nuevamente.';
  static const retry = 'Reintentar';
  static const requiresAccount =
      'Para ver estadísticas necesitas iniciar sesión.';
  static const summary = 'Resumen';
  static const games = 'Partidas';
  static const wins = 'Victorias';
  static const losses = 'Derrotas';
  static const draws = 'Empates';
  static const abandoned = 'Abandonadas';
  static const winRate = 'Tasa de victoria';
  static const lossRate = 'Tasa de derrota';
  static const drawRate = 'Tasa de empates';
  static const moves = 'Movimientos';
  static const totalMoves = 'Total';
  static const averageMoves = 'Promedio por partida';
  static const longest = 'Partida más larga';
  static const shortest = 'Partida más corta';
  static const byColor = 'Por color';
  static const white = 'Blancas';
  static const black = 'Negras';

  static String countLabel(String name, int value) => '$name: $value';

  static String percentLabel(String name, int value) =>
      '$name: $value por ciento';

  static String averageLabel(double value) =>
      value == value.roundToDouble()
          ? value.toInt().toString()
          : value.toStringAsFixed(1);
}
