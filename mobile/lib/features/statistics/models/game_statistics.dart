class ColorStatistics {
  const ColorStatistics({
    required this.games,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.winRate,
  });

  final int games;
  final int wins;
  final int losses;
  final int draws;
  final int winRate;

  factory ColorStatistics.empty() {
    return const ColorStatistics(
      games: 0,
      wins: 0,
      losses: 0,
      draws: 0,
      winRate: 0,
    );
  }

  factory ColorStatistics.fromJson(Map<String, dynamic> json) {
    return ColorStatistics(
      games: (json['games'] as num?)?.toInt() ?? 0,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      losses: (json['losses'] as num?)?.toInt() ?? 0,
      draws: (json['draws'] as num?)?.toInt() ?? 0,
      winRate: (json['winRate'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Resumen de partidas terminadas del usuario autenticado.
class GameStatistics {
  const GameStatistics({
    required this.totalGames,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.abandoned,
    required this.winRate,
    required this.lossRate,
    required this.drawRate,
    required this.totalMoves,
    required this.averageMoves,
    required this.longestGameMoves,
    required this.shortestGameMoves,
    required this.white,
    required this.black,
  });

  final int totalGames;
  final int wins;
  final int losses;
  final int draws;
  final int abandoned;
  final int winRate;
  final int lossRate;
  final int drawRate;
  final int totalMoves;
  final double averageMoves;
  final int longestGameMoves;
  final int shortestGameMoves;
  final ColorStatistics white;
  final ColorStatistics black;

  bool get isEmpty => totalGames == 0 && abandoned == 0;

  factory GameStatistics.empty() {
    return GameStatistics(
      totalGames: 0,
      wins: 0,
      losses: 0,
      draws: 0,
      abandoned: 0,
      winRate: 0,
      lossRate: 0,
      drawRate: 0,
      totalMoves: 0,
      averageMoves: 0,
      longestGameMoves: 0,
      shortestGameMoves: 0,
      white: ColorStatistics.empty(),
      black: ColorStatistics.empty(),
    );
  }

  factory GameStatistics.fromJson(Map<String, dynamic> json) {
    return GameStatistics(
      totalGames: (json['totalGames'] as num?)?.toInt() ?? 0,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      losses: (json['losses'] as num?)?.toInt() ?? 0,
      draws: (json['draws'] as num?)?.toInt() ?? 0,
      abandoned: (json['abandoned'] as num?)?.toInt() ?? 0,
      winRate: (json['winRate'] as num?)?.toInt() ?? 0,
      lossRate: (json['lossRate'] as num?)?.toInt() ?? 0,
      drawRate: (json['drawRate'] as num?)?.toInt() ?? 0,
      totalMoves: (json['totalMoves'] as num?)?.toInt() ?? 0,
      averageMoves: (json['averageMoves'] as num?)?.toDouble() ?? 0,
      longestGameMoves: (json['longestGameMoves'] as num?)?.toInt() ?? 0,
      shortestGameMoves: (json['shortestGameMoves'] as num?)?.toInt() ?? 0,
      white: json['white'] is Map
          ? ColorStatistics.fromJson(Map<String, dynamic>.from(json['white'] as Map))
          : ColorStatistics.empty(),
      black: json['black'] is Map
          ? ColorStatistics.fromJson(Map<String, dynamic>.from(json['black'] as Map))
          : ColorStatistics.empty(),
    );
  }
}
