import type { Request, Response, NextFunction } from "express";
import type { ChessCoachClient } from "../services/gemini.service.js";
import { parseChessTutorRequest } from "../utils/chessCoachValidation.js";

export function createChessCoachController(service: ChessCoachClient) {
  return async function chessCoachController(
    req: Request,
    res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const context = parseChessTutorRequest(req.body);
      const { answer } = await service.askCoach(context);
      res.status(200).json({ answer });
    } catch (error) {
      next(error);
    }
  };
}
