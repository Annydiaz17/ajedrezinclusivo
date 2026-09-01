import { Router } from "express";
import { createLearningController } from "../controllers/learningController.js";
import { createRequireAuth } from "../middleware/requireAuth.js";
import type { LearningService } from "../services/learning.service.js";
import type { JwtService } from "../services/jwt.service.js";

export function createLearningRouter(learning: LearningService, jwt: JwtService): Router {
  const router = Router();
  const controller = createLearningController(learning);
  const requireAuth = createRequireAuth(jwt);

  router.get("/lessons", (req, res, next) => {
    void controller.listLessons(req, res, next);
  });
  router.get("/progress", requireAuth, (req, res, next) => {
    void controller.listProgress(req, res, next);
  });
  router.get("/lessons/:id/progress", requireAuth, (req, res, next) => {
    void controller.getLessonProgress(req, res, next);
  });
  router.post("/lessons/:id/start", requireAuth, (req, res, next) => {
    void controller.start(req, res, next);
  });
  router.put("/lessons/:id/progress", requireAuth, (req, res, next) => {
    void controller.updateProgress(req, res, next);
  });
  router.post("/lessons/:id/complete", requireAuth, (req, res, next) => {
    void controller.complete(req, res, next);
  });
  router.post("/lessons/:lessonId/steps/:stepId/attempt", requireAuth, (req, res, next) => {
    void controller.recordAttempt(req, res, next);
  });
  router.get("/lessons/:id", (req, res, next) => {
    void controller.getLesson(req, res, next);
  });
  return router;
}
