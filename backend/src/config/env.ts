import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

function loadBackendEnv(): void {
  const backendRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
  const envPath = path.join(backendRoot, ".env");
  if (!fs.existsSync(envPath)) {
    return;
  }

  const text = fs.readFileSync(envPath, "utf8");
  for (const rawLine of text.split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line || line.startsWith("#")) {
      continue;
    }
    const separator = line.indexOf("=");
    if (separator <= 0) {
      continue;
    }
    const name = line.slice(0, separator).trim();
    if (!/^[A-Z_][A-Z0-9_]*$/i.test(name)) {
      continue;
    }
    let value = line.slice(separator + 1).trim();
    const quoted =
      (value.startsWith('"') && value.endsWith('"')) ||
      (value.startsWith("'") && value.endsWith("'"));
    if (quoted) {
      value = value.slice(1, -1);
    }
    process.env[name] = value;
  }
}

loadBackendEnv();

const port = Number(process.env.PORT ?? 3001);

export const env = {
  nodeEnv: process.env.NODE_ENV ?? "development",
  port: Number.isFinite(port) ? port : 3001,
  // En clientes nativos (Flutter) CORS no aplica; se mantiene para posibles
  // herramientas web locales. Usar "*" en desarrollo si se necesita flexibilidad.
  corsOrigin: process.env.CORS_ORIGIN ?? "*",
  // Reservadas para fases posteriores (sin valores secretos en el repositorio)
  databaseUrl: process.env.DATABASE_URL ?? "",
  geminiApiKey: process.env.GEMINI_API_KEY ?? "",
  geminiModel: process.env.GEMINI_MODEL || "gemini-3.6-flash",
  geminiTimeoutMs: Number(process.env.GEMINI_TIMEOUT_MS ?? 45_000) || 45_000,
  jwtSecret: process.env.JWT_SECRET ?? "",
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || "7d",
} as const;
