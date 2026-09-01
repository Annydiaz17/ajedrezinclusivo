import { randomUUID } from "node:crypto";
import { AppError } from "../middleware/errorHandler.js";
import type {
  CreateGameInput,
  CreateMoveInput,
  GameRecord,
  GameResult,
  GameWithMoves,
  MoveRecord,
} from "../types/game.js";
import { expectedMoveColor, expectedMoveNumber } from "../utils/gameValidation.js";
import type { GameStatisticsRow } from "../types/gameStatistics.js";
import type { GameListQuery, GameRepository } from "./gameRepository.js";

function cloneGame(game: GameRecord): GameRecord {
  return { ...game };
}

function cloneMove(move: MoveRecord): MoveRecord {
  return { ...move };
}

export class MemoryGameRepository implements GameRepository {
  private readonly games = new Map<string, GameRecord>();
  private readonly moves = new Map<string, MoveRecord[]>();

  async createGame(userId: string, input: CreateGameInput): Promise<GameRecord> {
    const now = new Date().toISOString();
    const game: GameRecord = {
      id: randomUUID(),
      userId,
      status: "ACTIVE",
      playerColor: input.playerColor,
      difficulty: input.difficulty,
      result: null,
      initialFen: input.initialFen,
      currentFen: input.initialFen,
      finalFen: null,
      moveCount: 0,
      createdAt: now,
      updatedAt: now,
      startedAt: now,
      finishedAt: null,
    };
    this.games.set(game.id, game);
    this.moves.set(game.id, []);
    return cloneGame(game);
  }

  async listGames(
    userId: string,
    query: GameListQuery,
  ): Promise<{ games: GameRecord[]; total: number }> {
    const all = [...this.games.values()]
      .filter((game) => game.userId === userId)
      .sort((a, b) => (a.createdAt < b.createdAt ? 1 : -1));
    const start = (query.page - 1) * query.limit;
    return {
      total: all.length,
      games: all.slice(start, start + query.limit).map(cloneGame),
    };
  }

  async listStatisticsRows(userId: string): Promise<GameStatisticsRow[]> {
    return [...this.games.values()]
      .filter((game) => game.userId === userId)
      .map((game) => ({
        status: game.status,
        result: game.result,
        playerColor: game.playerColor,
        moveCount: game.moveCount,
      }));
  }

  async getGameForUser(userId: string, gameId: string): Promise<GameWithMoves | null> {
    const game = this.games.get(gameId);
    if (!game || game.userId !== userId) {
      return null;
    }
    return {
      ...cloneGame(game),
      moves: (this.moves.get(gameId) ?? []).map(cloneMove),
    };
  }

  async addMove(
    userId: string,
    gameId: string,
    input: CreateMoveInput,
  ): Promise<GameWithMoves> {
    const game = this.requireOwnedActive(userId, gameId);
    const existing = this.moves.get(gameId) ?? [];
    if (existing.some((move) => move.ply === input.ply)) {
      throw new AppError("Ya existe un movimiento con ese ply.", 409);
    }
    if (input.ply !== game.moveCount + 1) {
      throw new AppError("El ply no es el siguiente esperado.", 400);
    }
    if (input.moveNumber !== expectedMoveNumber(input.ply)) {
      throw new AppError("El número de jugada no es correcto.", 400);
    }
    if (input.color !== expectedMoveColor(input.ply)) {
      throw new AppError("El color del movimiento no es correcto.", 400);
    }

    const now = new Date().toISOString();
    const move: MoveRecord = {
      id: randomUUID(),
      gameId,
      ply: input.ply,
      moveNumber: input.moveNumber,
      color: input.color,
      from: input.from,
      to: input.to,
      san: input.san,
      uci: input.uci,
      fenAfter: input.fenAfter,
      capturedPiece: input.capturedPiece ?? null,
      promotion: input.promotion ?? null,
      isCheck: input.isCheck ?? null,
      isCheckmate: input.isCheckmate ?? null,
      createdAt: now,
    };
    const nextMoves = [...existing, move].sort((a, b) => a.ply - b.ply);
    const nextGame: GameRecord = {
      ...game,
      currentFen: input.fenAfter,
      moveCount: game.moveCount + 1,
      updatedAt: now,
    };
    this.moves.set(gameId, nextMoves);
    this.games.set(gameId, nextGame);
    return {
      ...cloneGame(nextGame),
      moves: nextMoves.map(cloneMove),
    };
  }

  async finishGame(
    userId: string,
    gameId: string,
    input: { result: GameResult; finalFen: string },
  ): Promise<GameRecord> {
    const game = this.requireOwnedActive(userId, gameId);
    const now = new Date().toISOString();
    const next: GameRecord = {
      ...game,
      status: "FINISHED",
      result: input.result,
      finalFen: input.finalFen,
      currentFen: input.finalFen,
      finishedAt: now,
      updatedAt: now,
    };
    this.games.set(gameId, next);
    return cloneGame(next);
  }

  async abandonGame(userId: string, gameId: string): Promise<GameRecord> {
    const game = this.requireOwnedActive(userId, gameId);
    const now = new Date().toISOString();
    const next: GameRecord = {
      ...game,
      status: "ABANDONED",
      finishedAt: now,
      updatedAt: now,
    };
    this.games.set(gameId, next);
    return cloneGame(next);
  }

  async deleteGame(gameId: string): Promise<void> {
    this.games.delete(gameId);
    this.moves.delete(gameId);
  }

  async deleteGamesForUser(userId: string): Promise<void> {
    for (const game of [...this.games.values()]) {
      if (game.userId === userId) {
        await this.deleteGame(game.id);
      }
    }
  }

  async findMove(gameId: string, ply: number): Promise<MoveRecord | null> {
    return this.moves.get(gameId)?.find((move) => move.ply === ply) ?? null;
  }

  private requireOwnedActive(userId: string, gameId: string): GameRecord {
    const game = this.games.get(gameId);
    if (!game || game.userId !== userId) {
      throw new AppError("La partida no existe.", 404);
    }
    if (game.status !== "ACTIVE") {
      throw new AppError("La partida ya no está activa.", 409);
    }
    return game;
  }
}
