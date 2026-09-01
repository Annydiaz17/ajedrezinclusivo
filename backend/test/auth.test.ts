import assert from "node:assert/strict";
import { createServer, type Server } from "node:http";
import type { AddressInfo } from "node:net";
import { describe, it } from "node:test";
import { createApp } from "../src/app.js";
import { MemoryUserRepository } from "../src/repositories/memoryUserRepository.js";
import { FakeGeminiService } from "../src/services/fakeGemini.service.js";
import { JoseJwtService } from "../src/services/jwt.service.js";

process.env.NODE_ENV = "test";

const jwt = new JoseJwtService("unit-test-jwt-secret-ajedrez-inclusivo", "1h");

async function listen(app: ReturnType<typeof createApp>) {
  const server = createServer(app);
  await new Promise<void>((resolve) => {
    server.listen(0, "127.0.0.1", () => resolve());
  });
  const address = server.address() as AddressInfo;
  return { server, url: `http://127.0.0.1:${address.port}` };
}

async function closeServer(server: Server) {
  await new Promise<void>((resolve, reject) => {
    server.close((error) => {
      if (error) reject(error);
      else resolve();
    });
  });
}

type Json = Record<string, unknown>;

async function request(
  url: string,
  path: string,
  options: { method?: string; body?: unknown; token?: string } = {},
): Promise<{ status: number; json: Json }> {
  const headers: Record<string, string> = { Accept: "application/json" };
  if (options.body !== undefined) {
    headers["Content-Type"] = "application/json";
  }
  if (options.token) {
    headers.Authorization = `Bearer ${options.token}`;
  }
  const response = await fetch(`${url}${path}`, {
    method: options.method ?? "GET",
    headers,
    body: options.body === undefined ? undefined : JSON.stringify(options.body),
  });
  const json = (await response.json()) as Json;
  return { status: response.status, json };
}

function app() {
  return createApp({
    userRepository: new MemoryUserRepository(),
    jwtService: jwt,
  });
}

describe("auth y settings", () => {
  it("registra un usuario correctamente", async () => {
    const { server, url } = await listen(app());
    try {
      const { status, json } = await request(url, "/api/auth/register", {
        method: "POST",
        body: {
          email: "Usuario@Example.com",
          password: "secreto12",
          displayName: "Ana",
        },
      });
      assert.equal(status, 201);
      assert.equal((json.user as Json).email, "usuario@example.com");
      assert.equal((json.user as Json).displayName, "Ana");
      assert.equal(typeof json.accessToken, "string");
      assert.equal((json.user as Json).passwordHash, undefined);
      assert.doesNotMatch(JSON.stringify(json), /passwordHash/);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un email duplicado", async () => {
    const users = new MemoryUserRepository();
    const { server, url } = await listen(
      createApp({ userRepository: users, jwtService: jwt }),
    );
    try {
      const body = {
        email: "dup@example.com",
        password: "secreto12",
        displayName: "Uno",
      };
      await request(url, "/api/auth/register", { method: "POST", body });
      const { status, json } = await request(url, "/api/auth/register", {
        method: "POST",
        body,
      });
      assert.equal(status, 409);
      assert.match(String(json.message), /correo/i);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un email inválido", async () => {
    const { server, url } = await listen(app());
    try {
      const { status } = await request(url, "/api/auth/register", {
        method: "POST",
        body: { email: "no-es-correo", password: "secreto12", displayName: "Ana" },
      });
      assert.equal(status, 400);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza una contraseña demasiado corta", async () => {
    const { server, url } = await listen(app());
    try {
      const { status, json } = await request(url, "/api/auth/register", {
        method: "POST",
        body: { email: "corta@example.com", password: "123", displayName: "Ana" },
      });
      assert.equal(status, 400);
      assert.match(String(json.message), /8 caracteres/);
    } finally {
      await closeServer(server);
    }
  });

  it("inicia sesión con credenciales correctas", async () => {
    const users = new MemoryUserRepository();
    const { server, url } = await listen(
      createApp({ userRepository: users, jwtService: jwt }),
    );
    try {
      await request(url, "/api/auth/register", {
        method: "POST",
        body: { email: "login@example.com", password: "secreto12", displayName: "Ana" },
      });
      const { status, json } = await request(url, "/api/auth/login", {
        method: "POST",
        body: { email: "login@example.com", password: "secreto12" },
      });
      assert.equal(status, 200);
      assert.equal(typeof json.accessToken, "string");
      assert.equal((json.user as Json).email, "login@example.com");
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza una contraseña incorrecta", async () => {
    const { server, url } = await listen(app());
    try {
      await request(url, "/api/auth/register", {
        method: "POST",
        body: { email: "bad@example.com", password: "secreto12", displayName: "Ana" },
      });
      const { status, json } = await request(url, "/api/auth/login", {
        method: "POST",
        body: { email: "bad@example.com", password: "otra-clave" },
      });
      assert.equal(status, 401);
      assert.equal(json.message, "Correo o contraseña incorrectos.");
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un usuario inexistente sin revelar si existe", async () => {
    const { server, url } = await listen(app());
    try {
      const { status, json } = await request(url, "/api/auth/login", {
        method: "POST",
        body: { email: "nadie@example.com", password: "secreto12" },
      });
      assert.equal(status, 401);
      assert.equal(json.message, "Correo o contraseña incorrectos.");
    } finally {
      await closeServer(server);
    }
  });

  it("acepta un JWT válido en /me", async () => {
    const { server, url } = await listen(app());
    try {
      const registered = await request(url, "/api/auth/register", {
        method: "POST",
        body: { email: "me@example.com", password: "secreto12", displayName: "Ana" },
      });
      const { status, json } = await request(url, "/api/auth/me", {
        token: String(registered.json.accessToken),
      });
      assert.equal(status, 200);
      assert.equal(json.email, "me@example.com");
      assert.equal(json.passwordHash, undefined);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un JWT inválido", async () => {
    const { server, url } = await listen(app());
    try {
      const { status } = await request(url, "/api/auth/me", {
        token: "esto-no-es-un-jwt",
      });
      assert.equal(status, 401);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un JWT expirado", async () => {
    const users = new MemoryUserRepository();
      const shortJwt = new JoseJwtService("unit-test-jwt-secret-ajedrez-inclusivo", "1ms");
    const { server, url } = await listen(
      createApp({ userRepository: users, jwtService: shortJwt }),
    );
    try {
      const registered = await request(url, "/api/auth/register", {
        method: "POST",
        body: { email: "exp@example.com", password: "secreto12", displayName: "Ana" },
      });
      await new Promise((resolve) => setTimeout(resolve, 40));
      const { status, json } = await request(url, "/api/auth/me", {
        token: String(registered.json.accessToken),
      });
      assert.equal(status, 401);
      assert.match(String(json.message), /caducado|inválido/i);
    } finally {
      await closeServer(server);
    }
  });

  it("el entrenador Gemini sigue público sin token", async () => {
    const fake = new FakeGeminiService({
      answer: "El peón avanza una casilla.",
    });
    const { server, url } = await listen(
      createApp({
        userRepository: new MemoryUserRepository(),
        jwtService: jwt,
        geminiService: fake,
      }),
    );
    try {
      const { status, json } = await request(url, "/api/ai/chess/coach", {
        method: "POST",
        body: { question: "¿Qué es un peón?" },
      });
      assert.equal(status, 200);
      assert.equal(json.answer, "El peón avanza una casilla.");
      assert.equal(fake.calls, 1);
    } finally {
      await closeServer(server);
    }
  });

  it("protege endpoints sin token", async () => {
    const { server, url } = await listen(app());
    try {
      const me = await request(url, "/api/auth/me");
      const settings = await request(url, "/api/settings/accessibility");
      assert.equal(me.status, 401);
      assert.equal(settings.status, 401);
    } finally {
      await closeServer(server);
    }
  });

  it("crea usuario y su configuración por defecto", async () => {
    const { server, url } = await listen(app());
    try {
      const registered = await request(url, "/api/auth/register", {
        method: "POST",
        body: { email: "cfg@example.com", password: "secreto12", displayName: "Ana" },
      });
      const { status, json } = await request(url, "/api/settings/accessibility", {
        token: String(registered.json.accessToken),
      });
      assert.equal(status, 200);
      assert.equal(json.textScale, 1);
      assert.equal(json.highContrast, false);
      assert.equal(json.voiceEnabled, false);
      assert.equal(json.confirmMoves, true);
      assert.equal(json.voiceVolume, 80);
    } finally {
      await closeServer(server);
    }
  });

  it("actualiza la configuración de accesibilidad", async () => {
    const { server, url } = await listen(app());
    try {
      const registered = await request(url, "/api/auth/register", {
        method: "POST",
        body: { email: "put@example.com", password: "secreto12", displayName: "Ana" },
      });
      const token = String(registered.json.accessToken);
      const { status, json } = await request(url, "/api/settings/accessibility", {
        method: "PUT",
        token,
        body: {
          textScale: 1.2,
          highContrast: true,
          voiceEnabled: true,
          voiceSpeed: 0.5,
          confirmMoves: false,
          voiceVolume: 1.0,
          voicePitch: 1.0,
        },
      });
      assert.equal(status, 200);
      assert.equal(json.textScale, 1.2);
      assert.equal(json.highContrast, true);
      assert.equal(json.voiceEnabled, true);
      assert.equal(json.confirmMoves, false);
      assert.equal(json.voiceVolume, 100);
      assert.equal(json.voicePitch, 1);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza valores de configuración fuera de rango", async () => {
    const { server, url } = await listen(app());
    try {
      const registered = await request(url, "/api/auth/register", {
        method: "POST",
        body: { email: "range@example.com", password: "secreto12", displayName: "Ana" },
      });
      const { status } = await request(url, "/api/settings/accessibility", {
        method: "PUT",
        token: String(registered.json.accessToken),
        body: {
          textScale: 9,
          highContrast: true,
          voiceEnabled: true,
          voiceSpeed: 0.5,
          confirmMoves: true,
          voiceVolume: 80,
          voicePitch: 1,
        },
      });
      assert.equal(status, 400);
    } finally {
      await closeServer(server);
    }
  });

  it("crea el usuario y su relación de configuración", async () => {
    const users = new MemoryUserRepository();
    const user = await users.createUser({
      email: "rel@example.com",
      passwordHash: "hash-argon2-ficticio",
      displayName: "Ana",
    });
    const settings = await users.getSettings(user.id);
    assert.equal(user.email, "rel@example.com");
    assert.ok(settings);
    assert.equal(settings.confirmMoves, true);
    assert.equal(settings.textScale, "normal");
  });
});
