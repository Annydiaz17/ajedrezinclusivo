export const STARTING_FEN =
  "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";

export const GAME_STATUSES = ["ACTIVE", "FINISHED", "ABANDONED"] as const;
export const PLAYER_COLORS = ["WHITE", "BLACK"] as const;
export const GAME_DIFFICULTIES = [
  "BEGINNER",
  "EASY",
  "INTERMEDIATE",
  "ADVANCED",
] as const;
export const GAME_RESULTS = ["WHITE_WIN", "BLACK_WIN", "DRAW"] as const;

export type GameStatus = (typeof GAME_STATUSES)[number];
export type PlayerColor = (typeof PLAYER_COLORS)[number];
export type GameDifficulty = (typeof GAME_DIFFICULTIES)[number];
export type GameResult = (typeof GAME_RESULTS)[number];

export type MoveRecord = {
  id: string;
  gameId: string;
  ply: number;
  moveNumber: number;
  color: PlayerColor;
  from: string;
  to: string;
  san: string;
  uci: string;
  fenAfter: string;
  capturedPiece: string | null;
  promotion: string | null;
  isCheck: boolean | null;
  isCheckmate: boolean | null;
  createdAt: string;
};

export type GameRecord = {
  id: string;
  userId: string;
  status: GameStatus;
  playerColor: PlayerColor;
  difficulty: GameDifficulty;
  result: GameResult | null;
  initialFen: string;
  currentFen: string;
  finalFen: string | null;
  moveCount: number;
  createdAt: string;
  updatedAt: string;
  startedAt: string;
  finishedAt: string | null;
};

export type GameWithMoves = GameRecord & { moves: MoveRecord[] };

export type CreateGameInput = {
  playerColor: PlayerColor;
  difficulty: GameDifficulty;
  initialFen: string;
};

export type CreateMoveInput = {
  ply: number;
  moveNumber: number;
  color: PlayerColor;
  from: string;
  to: string;
  san: string;
  uci: string;
  fenAfter: string;
  capturedPiece?: string | null;
  promotion?: string | null;
  isCheck?: boolean | null;
  isCheckmate?: boolean | null;
};

export type PublicGame = Omit<GameRecord, "userId">;
export type PublicGameWithMoves = PublicGame & { moves: MoveRecord[] };
export type PublicGameList = {
  games: PublicGame[];
  page: number;
  limit: number;
  total: number;
};

export function toPublicGame(game: GameRecord): PublicGame {
  const { userId: _userId, ...rest } = game;
  void _userId;
  return rest;
}

export function toPublicGameWithMoves(game: GameWithMoves): PublicGameWithMoves {
  return {
    ...toPublicGame(game),
    moves: game.moves,
  };
}
