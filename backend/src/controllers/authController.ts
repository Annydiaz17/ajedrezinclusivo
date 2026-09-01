import type { NextFunction, Request, Response } from "express";
import type { AuthService } from "../services/auth.service.js";
import type { AuthedRequest } from "../middleware/requireAuth.js";

export function createAuthController(auth: AuthService) {
  return {
    async register(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await auth.register(req.body);
        res.status(201).json(result);
      } catch (error) {
        next(error);
      }
    },
    async login(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await auth.login(req.body);
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async me(req: Request, res: Response, next: NextFunction) {
      try {
        const user = await auth.me((req as AuthedRequest).userId);
        res.status(200).json(user);
      } catch (error) {
        next(error);
      }
    },
  };
}

export function createSettingsController(auth: AuthService) {
  return {
    async get(req: Request, res: Response, next: NextFunction) {
      try {
        const settings = await auth.getSettings((req as AuthedRequest).userId);
        res.status(200).json(settings);
      } catch (error) {
        next(error);
      }
    },
    async put(req: Request, res: Response, next: NextFunction) {
      try {
        const settings = await auth.updateSettings(
          (req as AuthedRequest).userId,
          req.body,
        );
        res.status(200).json(settings);
      } catch (error) {
        next(error);
      }
    },
  };
}
