import type { NextFunction, Request, Response } from "express";
import { AppError } from "./errorHandler.js";
import type { JwtService } from "../services/jwt.service.js";

export type AuthedRequest = Request & { userId: string };

export function createRequireAuth(jwt: JwtService) {
  return async function requireAuth(
    req: Request,
    _res: Response,
    next: NextFunction,
  ): Promise<void> {
    try {
      const header = req.header("authorization") ?? req.header("Authorization") ?? "";
      const match = header.match(/^Bearer\s+(.+)$/i);
      if (!match) {
        throw new AppError("No autorizado.", 401);
      }
      const { userId } = await jwt.verify(match[1].trim());
      (req as AuthedRequest).userId = userId;
      next();
    } catch (error) {
      next(error);
    }
  };
}
