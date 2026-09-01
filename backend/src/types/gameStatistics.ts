import type { GameResult, GameStatus, PlayerColor } from "./game.js";

export type GameStatisticsRow = {
  status: GameStatus;
  result: GameResult | null;
  playerColor: PlayerColor;
  moveCount: number;
};

export type ColorStatistics = {
  games: number;
  wins: number;
  losses: number;
  draws: number;
  winRate: number;
};

export type PublicGameStatistics = {
  totalGames: number;
  wins: number;
  losses: number;
  draws: number;
  abandoned: number;
  winRate: number;
  lossRate: number;
  drawRate: number;
  totalMoves: number;
  averageMoves: number;
  longestGameMoves: number;
  shortestGameMoves: number;
  white: ColorStatistics;
  black: ColorStatistics;
};

function emptyColor(): ColorStatistics {
  return { games: 0, wins: 0, losses: 0, draws: 0, winRate: 0 };
}

export function emptyGameStatistics(): PublicGameStatistics {
  return {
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
    white: emptyColor(),
    black: emptyColor(),
  };
}

export function percent(part: number, whole: number): number {
  if (whole <= 0) return 0;
  return Math.round((part / whole) * 100);
}

function outcomeOf(row: GameStatisticsRow): "win" | "loss" | "draw" | null {
  if (row.status !== "FINISHED" || row.result == null) return null;
  if (row.result === "DRAW") return "draw";
  const userIsWhite = row.playerColor === "WHITE";
  if (row.result === "WHITE_WIN") return userIsWhite ? "win" : "loss";
  return userIsWhite ? "loss" : "win";
}

/** Agrega filas de `Game`. ACTIVE no cuenta. FINISHED alimenta W/L/D y movimientos. */
export function computeGameStatistics(rows: GameStatisticsRow[]): PublicGameStatistics {
  const stats = emptyGameStatistics();
  const finishedMoves: number[] = [];

  for (const row of rows) {
    if (row.status === "ABANDONED") {
      stats.abandoned += 1;
      continue;
    }
    if (row.status !== "FINISHED") continue;

    stats.totalGames += 1;
    finishedMoves.push(row.moveCount);
    const color = row.playerColor === "BLACK" ? stats.black : stats.white;
    color.games += 1;
    const outcome = outcomeOf(row);
    if (outcome === "win") {
      stats.wins += 1;
      color.wins += 1;
    } else if (outcome === "loss") {
      stats.losses += 1;
      color.losses += 1;
    } else if (outcome === "draw") {
      stats.draws += 1;
      color.draws += 1;
    }
  }

  stats.winRate = percent(stats.wins, stats.totalGames);
  stats.lossRate = percent(stats.losses, stats.totalGames);
  stats.drawRate = percent(stats.draws, stats.totalGames);
  stats.white.winRate = percent(stats.white.wins, stats.white.games);
  stats.black.winRate = percent(stats.black.wins, stats.black.games);

  if (finishedMoves.length > 0) {
    stats.totalMoves = finishedMoves.reduce((sum, value) => sum + value, 0);
    stats.averageMoves = Math.round((stats.totalMoves / finishedMoves.length) * 10) / 10;
    stats.longestGameMoves = Math.max(...finishedMoves);
    stats.shortestGameMoves = Math.min(...finishedMoves);
  }

  return stats;
}
