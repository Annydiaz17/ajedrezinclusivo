import type {
  CreateGameInput,
  CreateMoveInput,
  GameRecord,
  GameResult,
  GameWithMoves,
  MoveRecord,
} from "../types/game.js";
import type { GameStatisticsRow } from "../types/gameStatistics.js";

export type GameListQuery = {
  page: number;
  limit: number;
};

export type GameRepository = {
  createGame(userId: string, input: CreateGameInput): Promise<GameRecord>;
  listGames(
    userId: string,
    query: GameListQuery,
  ): Promise<{ games: GameRecord[]; total: number }>;
  listStatisticsRows(userId: string): Promise<GameStatisticsRow[]>;
  getGameForUser(userId: string, gameId: string): Promise<GameWithMoves | null>;
  addMove(userId: string, gameId: string, input: CreateMoveInput): Promise<GameWithMoves>;
  finishGame(
    userId: string,
    gameId: string,
    input: { result: GameResult; finalFen: string },
  ): Promise<GameRecord>;
  abandonGame(userId: string, gameId: string): Promise<GameRecord>;
  deleteGame(gameId: string): Promise<void>;
  deleteGamesForUser(userId: string): Promise<void>;
  findMove(gameId: string, ply: number): Promise<MoveRecord | null>;
};
