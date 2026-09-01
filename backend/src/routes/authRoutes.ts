import { Router } from "express";
import { createAuthController } from "../controllers/authController.js";
import { createRequireAuth } from "../middleware/requireAuth.js";
import type { AuthService } from "../services/auth.service.js";
import type { JwtService } from "../services/jwt.service.js";

export function createAuthRouter(auth: AuthService, jwt: JwtService): Router {
  const router = Router();
  const controller = createAuthController(auth);
  const requireAuth = createRequireAuth(jwt);

  router.post("/register", (req, res, next) => {
    void controller.register(req, res, next);
  });
  router.post("/login", (req, res, next) => {
    void controller.login(req, res, next);
  });
  router.get("/me", requireAuth, (req, res, next) => {
    void controller.me(req, res, next);
  });
  return router;
}
