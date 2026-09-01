import { AppError } from "../middleware/errorHandler.js";
import type { GameRepository } from "../repositories/gameRepository.js";
import {
  toPublicGame,
  toPublicGameWithMoves,
  type PublicGame,
  type PublicGameList,
  type PublicGameWithMoves,
} from "../types/game.js";
import {
  computeGameStatistics,
  type PublicGameStatistics,
} from "../types/gameStatistics.js";
import {
  parseCreateGameBody,
  parseCreateMoveBody,
  parseFinishBody,
  parseGameId,
  parsePagination,
} from "../utils/gameValidation.js";

export class GameService {
  constructor(private readonly games: GameRepository) {}

  async create(userId: string, body: unknown): Promise<{ game: PublicGame }> {
    const input = parseCreateGameBody(body);
    const game = await this.games.createGame(userId, input);
    return { game: toPublicGame(game) };
  }

  async list(
    userId: string,
    query: Record<string, unknown>,
  ): Promise<PublicGameList> {
    const pagination = parsePagination(query);
    const { games, total } = await this.games.listGames(userId, pagination);
    return {
      games: games.map(toPublicGame),
      page: pagination.page,
      limit: pagination.limit,
      total,
    };
  }

  async getStatistics(userId: string): Promise<{ statistics: PublicGameStatistics }> {
    const rows = await this.games.listStatisticsRows(userId);
    return { statistics: computeGameStatistics(rows) };
  }

  async get(userId: string, gameIdRaw: string): Promise<{ game: PublicGameWithMoves }> {
    const gameId = parseGameId(gameIdRaw);
    const game = await this.games.getGameForUser(userId, gameId);
    if (!game) {
      throw new AppError("La partida no existe.", 404);
    }
    return { game: toPublicGameWithMoves(game) };
  }

  async addMove(
    userId: string,
    gameIdRaw: string,
    body: unknown,
  ): Promise<{ game: PublicGameWithMoves }> {
    const gameId = parseGameId(gameIdRaw);
    const input = parseCreateMoveBody(body);
    const game = await this.games.addMove(userId, gameId, input);
    return { game: toPublicGameWithMoves(game) };
  }

  async finish(
    userId: string,
    gameIdRaw: string,
    body: unknown,
  ): Promise<{ game: PublicGame }> {
    const gameId = parseGameId(gameIdRaw);
    const input = parseFinishBody(body);
    const game = await this.games.finishGame(userId, gameId, input);
    return { game: toPublicGame(game) };
  }

  async abandon(userId: string, gameIdRaw: string): Promise<{ game: PublicGame }> {
    const gameId = parseGameId(gameIdRaw);
    const game = await this.games.abandonGame(userId, gameId);
    return { game: toPublicGame(game) };
  }
}
