import type { NextFunction, Request, Response } from "express";
import type { AuthedRequest } from "../middleware/requireAuth.js";
import type { GameService } from "../services/game.service.js";

export function createGameController(games: GameService) {
  return {
    async create(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await games.create((req as AuthedRequest).userId, req.body);
        res.status(201).json(result);
      } catch (error) {
        next(error);
      }
    },
    async list(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await games.list(
          (req as AuthedRequest).userId,
          req.query as Record<string, unknown>,
        );
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async statistics(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await games.getStatistics((req as AuthedRequest).userId);
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async get(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await games.get(
          (req as AuthedRequest).userId,
          String(req.params.id ?? ""),
        );
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async addMove(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await games.addMove(
          (req as AuthedRequest).userId,
          String(req.params.id ?? ""),
          req.body,
        );
        res.status(201).json(result);
      } catch (error) {
        next(error);
      }
    },
    async finish(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await games.finish(
          (req as AuthedRequest).userId,
          String(req.params.id ?? ""),
          req.body,
        );
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async abandon(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await games.abandon(
          (req as AuthedRequest).userId,
          String(req.params.id ?? ""),
        );
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
  };
}
