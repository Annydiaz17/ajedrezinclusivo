import { Router } from "express";
import type { ChessCoachClient } from "../services/gemini.service.js";
import type { AuthService } from "../services/auth.service.js";
import type { JwtService } from "../services/jwt.service.js";
import { createAiRouter } from "./aiRoutes.js";
import { createAuthRouter } from "./authRoutes.js";
import { createGameRouter } from "./gameRoutes.js";
import { healthRouter } from "./healthRoutes.js";
import { createSettingsRouter } from "./settingsRoutes.js";
import type { GameService } from "../services/game.service.js";
import type { LearningService } from "../services/learning.service.js";
import { createLearningRouter } from "./learningRoutes.js";

export function createApiRouter(options: {
  geminiService: ChessCoachClient;
  authService: AuthService;
  jwtService: JwtService;
  gameService: GameService;
  learningService: LearningService;
}): Router {
  const router = Router();
  router.use("/health", healthRouter);
  router.use("/ai", createAiRouter(options.geminiService));
  router.use("/auth", createAuthRouter(options.authService, options.jwtService));
  router.use("/settings", createSettingsRouter(options.authService, options.jwtService));
  router.use("/games", createGameRouter(options.gameService, options.jwtService));
  router.use("/learning", createLearningRouter(options.learningService, options.jwtService));
  return router;
}
