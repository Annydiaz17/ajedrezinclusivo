import { AppError } from "../middleware/errorHandler.js";
import { getPrisma } from "../services/prisma.service.js";
import type {
  CreateGameInput,
  CreateMoveInput,
  GameDifficulty,
  GameRecord,
  GameResult,
  GameStatus,
  GameWithMoves,
  MoveRecord,
  PlayerColor,
} from "../types/game.js";
import { expectedMoveColor, expectedMoveNumber } from "../utils/gameValidation.js";
import type { GameListQuery, GameRepository } from "./gameRepository.js";

function isPrismaCode(error: unknown, code: string): boolean {
  return (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    error.code === code
  );
}

function rethrowPrisma(error: unknown): never {
  if (error instanceof AppError) {
    throw error;
  }
  if (isPrismaCode(error, "P2002")) {
    throw new AppError("Ya existe un movimiento con ese ply.", 409);
  }
  if (isPrismaCode(error, "P2003")) {
    throw new AppError("La partida no existe.", 404);
  }
  if (isPrismaCode(error, "P2028")) {
    throw new AppError("No se pudo guardar el movimiento. Inténtalo de nuevo.", 503);
  }
  const name = error instanceof Error ? error.name : "";
  const code =
    typeof error === "object" && error !== null && "code" in error
      ? String(error.code)
      : "";
  if (
    name === "PrismaClientInitializationError" ||
    code === "P1001" ||
    code === "P1017" ||
    code === "P2021"
  ) {
    throw new AppError("La base de datos no está disponible.", 503);
  }
  throw error;
}

function asGame(row: {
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
  createdAt: Date;
  updatedAt: Date;
  startedAt: Date;
  finishedAt: Date | null;
}): GameRecord {
  return {
    id: row.id,
    userId: row.userId,
    status: row.status,
    playerColor: row.playerColor,
    difficulty: row.difficulty,
    result: row.result,
    initialFen: row.initialFen,
    currentFen: row.currentFen,
    finalFen: row.finalFen,
    moveCount: row.moveCount,
    createdAt: row.createdAt.toISOString(),
    updatedAt: row.updatedAt.toISOString(),
    startedAt: row.startedAt.toISOString(),
    finishedAt: row.finishedAt?.toISOString() ?? null,
  };
}

function asMove(row: {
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
  createdAt: Date;
}): MoveRecord {
  return {
    id: row.id,
    gameId: row.gameId,
    ply: row.ply,
    moveNumber: row.moveNumber,
    color: row.color,
    from: row.from,
    to: row.to,
    san: row.san,
    uci: row.uci,
    fenAfter: row.fenAfter,
    capturedPiece: row.capturedPiece,
    promotion: row.promotion,
    isCheck: row.isCheck,
    isCheckmate: row.isCheckmate,
    createdAt: row.createdAt.toISOString(),
  };
}

export class PrismaGameRepository implements GameRepository {
  async createGame(userId: string, input: CreateGameInput): Promise<GameRecord> {
    try {
      const row = await getPrisma().game.create({
        data: {
          userId,
          playerColor: input.playerColor,
          difficulty: input.difficulty,
          initialFen: input.initialFen,
          currentFen: input.initialFen,
        },
      });
      return asGame(row);
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async listGames(
    userId: string,
    query: GameListQuery,
  ): Promise<{ games: GameRecord[]; total: number }> {
    try {
      const prisma = getPrisma();
      const [rows, total] = await prisma.$transaction([
        prisma.game.findMany({
          where: { userId },
          orderBy: { createdAt: "desc" },
          skip: (query.page - 1) * query.limit,
          take: query.limit,
        }),
        prisma.game.count({ where: { userId } }),
      ]);
      return { games: rows.map(asGame), total };
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async listStatisticsRows(userId: string): Promise<
    Array<{
      status: GameStatus;
      result: GameResult | null;
      playerColor: PlayerColor;
      moveCount: number;
    }>
  > {
    try {
      const rows = await getPrisma().game.findMany({
        where: { userId },
        select: {
          status: true,
          result: true,
          playerColor: true,
          moveCount: true,
        },
      });
      return rows;
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async getGameForUser(userId: string, gameId: string): Promise<GameWithMoves | null> {
    try {
      const row = await getPrisma().game.findFirst({
        where: { id: gameId, userId },
        include: { moves: { orderBy: { ply: "asc" } } },
      });
      if (!row) return null;
      return {
        ...asGame(row),
        moves: row.moves.map(asMove),
      };
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async addMove(
    userId: string,
    gameId: string,
    input: CreateMoveInput,
  ): Promise<GameWithMoves> {
    try {
      const prisma = getPrisma();
      const game = await prisma.game.findFirst({ where: { id: gameId, userId } });
      if (!game) {
        throw new AppError("La partida no existe.", 404);
      }
      if (game.status !== "ACTIVE") {
        throw new AppError("La partida ya no está activa.", 409);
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

      // Sequential transaction: PgBouncer (Supabase pooler) does not support
      // interactive `$transaction(async (tx) => ...)`.
      try {
        await prisma.$transaction([
          prisma.move.create({
            data: {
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
            },
          }),
          prisma.game.update({
            where: { id: gameId },
            data: {
              currentFen: input.fenAfter,
              moveCount: { increment: 1 },
            },
          }),
        ]);
      } catch (error) {
        if (isPrismaCode(error, "P2002")) {
          throw new AppError("Ya existe un movimiento con ese ply.", 409);
        }
        throw error;
      }

      const updated = await prisma.game.findFirst({
        where: { id: gameId, userId },
        include: { moves: { orderBy: { ply: "asc" } } },
      });
      if (!updated) {
        throw new AppError("La partida no existe.", 404);
      }
      return {
        ...asGame(updated),
        moves: updated.moves.map(asMove),
      };
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async finishGame(
    userId: string,
    gameId: string,
    input: { result: GameResult; finalFen: string },
  ): Promise<GameRecord> {
    try {
      const game = await this.requireOwnedActive(userId, gameId);
      const row = await getPrisma().game.update({
        where: { id: game.id },
        data: {
          status: "FINISHED",
          result: input.result,
          finalFen: input.finalFen,
          currentFen: input.finalFen,
          finishedAt: new Date(),
        },
      });
      return asGame(row);
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async abandonGame(userId: string, gameId: string): Promise<GameRecord> {
    try {
      const game = await this.requireOwnedActive(userId, gameId);
      const row = await getPrisma().game.update({
        where: { id: game.id },
        data: {
          status: "ABANDONED",
          finishedAt: new Date(),
        },
      });
      return asGame(row);
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async deleteGame(gameId: string): Promise<void> {
    try {
      await getPrisma().game.delete({ where: { id: gameId } });
    } catch (error) {
      if (isPrismaCode(error, "P2025")) {
        return;
      }
      rethrowPrisma(error);
    }
  }

  async deleteGamesForUser(userId: string): Promise<void> {
    try {
      await getPrisma().game.deleteMany({ where: { userId } });
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async findMove(gameId: string, ply: number): Promise<MoveRecord | null> {
    try {
      const row = await getPrisma().move.findUnique({
        where: { gameId_ply: { gameId, ply } },
      });
      return row ? asMove(row) : null;
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  private async requireOwnedActive(userId: string, gameId: string) {
    const game = await getPrisma().game.findFirst({
      where: { id: gameId, userId },
    });
    if (!game) {
      throw new AppError("La partida no existe.", 404);
    }
    if (game.status !== "ACTIVE") {
      throw new AppError("La partida ya no está activa.", 409);
    }
    return game;
  }
}
