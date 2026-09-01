import * as jose from "jose";
import { env } from "../config/env.js";
import { AppError } from "../middleware/errorHandler.js";

export type JwtService = {
  sign(userId: string, expiresIn?: string): Promise<string>;
  verify(token: string): Promise<{ userId: string }>;
  assertConfigured(): void;
};

function isJwtExpired(error: unknown): boolean {
  if (typeof error !== "object" || error === null) {
    return false;
  }
  const details = error as { code?: string; name?: string; claim?: string };
  return (
    details.code === "ERR_JWT_EXPIRED" ||
    details.name === "JWTExpired" ||
    details.claim === "exp"
  );
}

export class JoseJwtService implements JwtService {
  constructor(
    private readonly secret = env.jwtSecret,
    private readonly expiresIn = env.jwtExpiresIn,
  ) {}

  private key() {
    this.assertConfigured();
    return new TextEncoder().encode(this.secret);
  }

  assertConfigured(): void {
    if (!this.secret.trim()) {
      throw new AppError("Autenticación no está configurada.", 503);
    }
  }

  async sign(userId: string, expiresIn = this.expiresIn): Promise<string> {
    return new jose.SignJWT({ userId })
      .setProtectedHeader({ alg: "HS256" })
      .setSubject(userId)
      .setIssuedAt()
      .setExpirationTime(expiresIn)
      .sign(this.key());
  }

  async verify(token: string): Promise<{ userId: string }> {
    try {
      const { payload } = await jose.jwtVerify(token, this.key());
      const userId =
        (typeof payload.userId === "string" && payload.userId) ||
        (typeof payload.sub === "string" && payload.sub) ||
        "";
      if (!userId) {
        throw new AppError("Token inválido.", 401);
      }
      return { userId };
    } catch (error) {
      if (error instanceof AppError) {
        throw error;
      }
      if (isJwtExpired(error)) {
        throw new AppError("La sesión ha caducado.", 401);
      }
      throw new AppError("Token inválido.", 401);
    }
  }
}
