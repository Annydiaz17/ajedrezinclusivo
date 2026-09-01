import { Router } from "express";
import { createChessCoachController } from "../controllers/chessCoachController.js";
import type { ChessCoachClient } from "../services/gemini.service.js";

export function createAiRouter(geminiService: ChessCoachClient): Router {
  const router = Router();
  router.post("/chess/coach", createChessCoachController(geminiService));
  return router;
}
