import { Router } from "express";
import { createSettingsController } from "../controllers/authController.js";
import { createRequireAuth } from "../middleware/requireAuth.js";
import type { AuthService } from "../services/auth.service.js";
import type { JwtService } from "../services/jwt.service.js";

export function createSettingsRouter(auth: AuthService, jwt: JwtService): Router {
  const router = Router();
  const controller = createSettingsController(auth);
  const requireAuth = createRequireAuth(jwt);

  router.get("/accessibility", requireAuth, (req, res, next) => {
    void controller.get(req, res, next);
  });
  router.put("/accessibility", requireAuth, (req, res, next) => {
    void controller.put(req, res, next);
  });
  return router;
}
