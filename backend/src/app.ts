import cors from "cors";
import express from "express";
import { env } from "./config/env.js";
import { errorHandler, notFoundHandler } from "./middleware/errorHandler.js";
import { requestLogger } from "./middleware/requestLogger.js";
import { createApiRouter } from "./routes/index.js";
import { AuthService } from "./services/auth.service.js";
import { GameService } from "./services/game.service.js";
import { GeminiService, type ChessCoachClient } from "./services/gemini.service.js";
import { JoseJwtService, type JwtService } from "./services/jwt.service.js";
import { MemoryGameRepository } from "./repositories/memoryGameRepository.js";
import { PrismaGameRepository } from "./repositories/prismaGameRepository.js";
import type { GameRepository } from "./repositories/gameRepository.js";
import { MemoryLearningRepository } from "./repositories/memoryLearningRepository.js";
import { PrismaLearningRepository } from "./repositories/prismaLearningRepository.js";
import type { LearningRepository } from "./repositories/learningRepository.js";
import { MemoryUserRepository } from "./repositories/memoryUserRepository.js";
import { PrismaUserRepository } from "./repositories/prismaUserRepository.js";
import type { UserRepository } from "./repositories/userRepository.js";
import { LearningService } from "./services/learning.service.js";
import { AppError } from "./middleware/errorHandler.js";

export type AppDependencies = {
  geminiService?: ChessCoachClient;
  userRepository?: UserRepository;
  gameRepository?: GameRepository;
  learningRepository?: LearningRepository;
  jwtService?: JwtService;
};

class UnconfiguredUserRepository implements UserRepository {
  async createUser(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async findByEmail(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async findById(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async getSettings(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async upsertSettings(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
}

class UnconfiguredGameRepository implements GameRepository {
  async createGame(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async listGames(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async listStatisticsRows(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async getGameForUser(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async addMove(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async finishGame(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async abandonGame(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async deleteGame(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async deleteGamesForUser(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async findMove(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
}

class UnconfiguredLearningRepository implements LearningRepository {
  async listPublishedLessons(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async getPublishedLesson(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async getLesson(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async getStep(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async countSteps(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async maxStepOrder(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async getProgress(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async listProgress(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async startProgress(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async updateProgress(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async completeProgress(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
  async recordAttempt(): Promise<never> {
    throw new AppError("La base de datos no está configurada.", 503);
  }
}

function useMemoryStores(): boolean {
  return env.nodeEnv === "test";
}

function defaultUserRepository(): UserRepository {
  if (useMemoryStores()) {
    return new MemoryUserRepository();
  }
  if (env.databaseUrl.trim()) {
    return new PrismaUserRepository();
  }
  return new UnconfiguredUserRepository();
}

function defaultGameRepository(): GameRepository {
  if (useMemoryStores()) {
    return new MemoryGameRepository();
  }
  if (env.databaseUrl.trim()) {
    return new PrismaGameRepository();
  }
  return new UnconfiguredGameRepository();
}

function defaultLearningRepository(): LearningRepository {
  if (useMemoryStores()) {
    return new MemoryLearningRepository();
  }
  if (env.databaseUrl.trim()) {
    return new PrismaLearningRepository();
  }
  return new UnconfiguredLearningRepository();
}

function corsOrigin(): boolean | string | string[] {
  const raw = env.corsOrigin.trim();
  if (!raw || raw === "*") {
    if (env.nodeEnv === "production") {
      return ["http://localhost:3001", "http://127.0.0.1:3001"];
    }
    return true;
  }
  const list = raw.split(",").map((item) => item.trim()).filter(Boolean);
  if (list.length === 0) {
    return true;
  }
  return list.length === 1 ? list[0] : list;
}

export function createApp(deps: AppDependencies = {}) {
  const app = express();
  const geminiService = deps.geminiService ?? new GeminiService();
  const userRepository = deps.userRepository ?? defaultUserRepository();
  const gameRepository = deps.gameRepository ?? defaultGameRepository();
  const learningRepository = deps.learningRepository ?? defaultLearningRepository();
  const jwtService = deps.jwtService ?? new JoseJwtService();
  const authService = new AuthService(userRepository, jwtService);
  const gameService = new GameService(gameRepository);
  const learningService = new LearningService(learningRepository);

  app.use(
    cors({
      origin: corsOrigin(),
    }),
  );
  app.use(express.json({ limit: "16kb" }));
  app.use(requestLogger);

  app.use(
    "/api",
    createApiRouter({
      geminiService,
      authService,
      jwtService,
      gameService,
      learningService,
    }),
  );

  app.use(notFoundHandler);
  app.use(errorHandler);

  return app;
}
