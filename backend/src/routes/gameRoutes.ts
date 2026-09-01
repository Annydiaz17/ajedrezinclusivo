import { Router } from "express";
import { createGameController } from "../controllers/gameController.js";
import { createRequireAuth } from "../middleware/requireAuth.js";
import type { GameService } from "../services/game.service.js";
import type { JwtService } from "../services/jwt.service.js";

export function createGameRouter(games: GameService, jwt: JwtService): Router {
  const router = Router();
  const controller = createGameController(games);
  const requireAuth = createRequireAuth(jwt);

  router.post("/", requireAuth, (req, res, next) => {
    void controller.create(req, res, next);
  });
  router.get("/", requireAuth, (req, res, next) => {
    void controller.list(req, res, next);
  });
  router.get("/statistics", requireAuth, (req, res, next) => {
    void controller.statistics(req, res, next);
  });
  router.post("/:id/moves", requireAuth, (req, res, next) => {
    void controller.addMove(req, res, next);
  });
  router.post("/:id/finish", requireAuth, (req, res, next) => {
    void controller.finish(req, res, next);
  });
  router.post("/:id/abandon", requireAuth, (req, res, next) => {
    void controller.abandon(req, res, next);
  });
  router.get("/:id", requireAuth, (req, res, next) => {
    void controller.get(req, res, next);
  });
  return router;
}
