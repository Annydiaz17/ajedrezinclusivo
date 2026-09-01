import type { NextFunction, Request, Response } from "express";
import type { AuthedRequest } from "../middleware/requireAuth.js";
import type { LearningService } from "../services/learning.service.js";

export function createLearningController(learning: LearningService) {
  return {
    async listLessons(_req: Request, res: Response, next: NextFunction) {
      try {
        const result = await learning.listLessons();
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async getLesson(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await learning.getLesson(String(req.params.id ?? ""));
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async listProgress(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await learning.listProgress((req as AuthedRequest).userId);
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async getLessonProgress(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await learning.getLessonProgress(
          (req as AuthedRequest).userId,
          String(req.params.id ?? ""),
        );
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async start(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await learning.startLesson(
          (req as AuthedRequest).userId,
          String(req.params.id ?? ""),
        );
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async updateProgress(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await learning.updateProgress(
          (req as AuthedRequest).userId,
          String(req.params.id ?? ""),
          req.body,
        );
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async complete(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await learning.completeLesson(
          (req as AuthedRequest).userId,
          String(req.params.id ?? ""),
        );
        res.status(200).json(result);
      } catch (error) {
        next(error);
      }
    },
    async recordAttempt(req: Request, res: Response, next: NextFunction) {
      try {
        const result = await learning.recordAttempt(
          (req as AuthedRequest).userId,
          String(req.params.lessonId ?? ""),
          String(req.params.stepId ?? ""),
          req.body,
        );
        res.status(201).json(result);
      } catch (error) {
        next(error);
      }
    },
  };
}
