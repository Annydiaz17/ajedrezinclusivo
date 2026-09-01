import assert from "node:assert/strict";
import { createServer, type Server } from "node:http";
import type { AddressInfo } from "node:net";
import { describe, it } from "node:test";
import { createApp } from "../src/app.js";
import { MemoryGameRepository } from "../src/repositories/memoryGameRepository.js";
import { MemoryUserRepository } from "../src/repositories/memoryUserRepository.js";
import { JoseJwtService } from "../src/services/jwt.service.js";
import { STARTING_FEN } from "../src/types/game.js";

process.env.NODE_ENV = "test";

const jwt = new JoseJwtService("unit-test-jwt-secret-ajedrez-inclusivo", "1h");
const FEN_E4 =
  "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1";
const FEN_E4_E5 =
  "rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq e6 0 2";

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

function app(games = new MemoryGameRepository()) {
  return createApp({
    userRepository: new MemoryUserRepository(),
    gameRepository: games,
    jwtService: jwt,
  });
}

async function register(
  url: string,
  email: string,
  displayName = "Ana",
): Promise<string> {
  const { json } = await request(url, "/api/auth/register", {
    method: "POST",
    body: { email, password: "secreto12", displayName },
  });
  return String(json.accessToken);
}

function createBody(overrides: Record<string, unknown> = {}) {
  return {
    playerColor: "WHITE",
    difficulty: "INTERMEDIATE",
    initialFen: STARTING_FEN,
    ...overrides,
  };
}

function e4Move(overrides: Record<string, unknown> = {}) {
  return {
    ply: 1,
    moveNumber: 1,
    color: "WHITE",
    from: "e2",
    to: "e4",
    san: "e4",
    uci: "e2e4",
    fenAfter: FEN_E4,
    ...overrides,
  };
}

describe("partidas y movimientos", () => {
  it("crea una partida autenticado", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "g1@example.com");
      const { status, json } = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody(),
      });
      const game = json.game as Json;
      assert.equal(status, 201);
      assert.equal(game.status, "ACTIVE");
      assert.equal(game.playerColor, "WHITE");
      assert.equal(game.difficulty, "INTERMEDIATE");
      assert.equal(game.moveCount, 0);
      assert.equal(game.currentFen, STARTING_FEN);
      assert.equal(game.initialFen, STARTING_FEN);
      assert.equal(game.result, null);
      assert.equal(game.userId, undefined);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza crear partida sin token", async () => {
    const { server, url } = await listen(app());
    try {
      const { status } = await request(url, "/api/games", {
        method: "POST",
        body: createBody(),
      });
      assert.equal(status, 401);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza una dificultad inválida", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "g3@example.com");
      const { status } = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody({ difficulty: "IMPOSIBLE" }),
      });
      assert.equal(status, 400);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un color inválido", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "g4@example.com");
      const { status } = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody({ playerColor: "RANDOM" }),
      });
      assert.equal(status, 400);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un FEN inválido", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "g5@example.com");
      const { status } = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody({ initialFen: "no-es-fen" }),
      });
      assert.equal(status, 400);
    } finally {
      await closeServer(server);
    }
  });

  it("ignora userId enviado en el cuerpo", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "g6@example.com", "Ana");
      const created = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody({ userId: "11111111-1111-4111-8111-111111111111" }),
      });
      const listed = await request(url, "/api/games", { token });
      assert.equal(created.status, 201);
      assert.equal((listed.json.games as Json[]).length, 1);
      assert.equal((created.json.game as Json).userId, undefined);
    } finally {
      await closeServer(server);
    }
  });

  it("lista solo las partidas propias y pagina", async () => {
    const { server, url } = await listen(app());
    try {
      const ana = await register(url, "list-ana@example.com", "Ana");
      const luis = await register(url, "list-luis@example.com", "Luis");
      await request(url, "/api/games", { method: "POST", token: ana, body: createBody() });
      await request(url, "/api/games", { method: "POST", token: ana, body: createBody() });
      await request(url, "/api/games", { method: "POST", token: ana, body: createBody() });
      await request(url, "/api/games", { method: "POST", token: luis, body: createBody() });

      const own = await request(url, "/api/games", { token: ana });
      assert.equal(own.status, 200);
      assert.equal(own.json.total, 3);
      assert.equal((own.json.games as Json[]).length, 3);

      const page = await request(url, "/api/games?page=1&limit=2", { token: ana });
      assert.equal(page.json.total, 3);
      assert.equal(page.json.limit, 2);
      assert.equal((page.json.games as Json[]).length, 2);

      const luisList = await request(url, "/api/games", { token: luis });
      assert.equal(luisList.json.total, 1);
      assert.equal(luisList.json.page, 1);
      assert.equal(luisList.json.limit, 20);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un límite de paginación excesivo", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "page@example.com");
      const { status } = await request(url, "/api/games?limit=999999", { token });
      assert.equal(status, 400);
    } finally {
      await closeServer(server);
    }
  });

  it("obtiene una partida propia con movimientos", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "detail@example.com");
      const created = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody(),
      });
      const id = String((created.json.game as Json).id);
      const { status, json } = await request(url, `/api/games/${id}`, { token });
      assert.equal(status, 200);
      assert.equal((json.game as Json).id, id);
      assert.ok(Array.isArray((json.game as Json).moves));
    } finally {
      await closeServer(server);
    }
  });

  it("devuelve 404 si la partida no existe", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "missing@example.com");
      const { status } = await request(
        url,
        "/api/games/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee",
        { token },
      );
      assert.equal(status, 404);
    } finally {
      await closeServer(server);
    }
  });

  it("devuelve 404 si la partida es de otro usuario", async () => {
    const { server, url } = await listen(app());
    try {
      const ana = await register(url, "own@example.com", "Ana");
      const luis = await register(url, "other@example.com", "Luis");
      const created = await request(url, "/api/games", {
        method: "POST",
        token: ana,
        body: createBody(),
      });
      const id = String((created.json.game as Json).id);
      const { status, json } = await request(url, `/api/games/${id}`, { token: luis });
      assert.equal(status, 404);
      assert.equal(json.userId, undefined);
      assert.equal(json.passwordHash, undefined);
      assert.equal(json.accessToken, undefined);
    } finally {
      await closeServer(server);
    }
  });

  it("guarda un movimiento, actualiza FEN y moveCount", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "move@example.com");
      const created = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody(),
      });
      const id = String((created.json.game as Json).id);
      const { status, json } = await request(url, `/api/games/${id}/moves`, {
        method: "POST",
        token,
        body: e4Move(),
      });
      const game = json.game as Json;
      assert.equal(status, 201);
      assert.equal(game.currentFen, FEN_E4);
      assert.equal(game.moveCount, 1);
      assert.equal(((game.moves as Json[])[0] as Json).uci, "e2e4");
      assert.equal(((game.moves as Json[])[0] as Json).san, "e4");
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un movimiento duplicado y no altera la partida", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "dup@example.com");
      const created = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody(),
      });
      const id = String((created.json.game as Json).id);
      await request(url, `/api/games/${id}/moves`, {
        method: "POST",
        token,
        body: e4Move(),
      });
      const dup = await request(url, `/api/games/${id}/moves`, {
        method: "POST",
        token,
        body: e4Move(),
      });
      const after = await request(url, `/api/games/${id}`, { token });
      assert.equal(dup.status, 409);
      assert.equal((after.json.game as Json).moveCount, 1);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un movimiento en partida inexistente", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "nomove@example.com");
      const { status } = await request(
        url,
        "/api/games/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee/moves",
        { method: "POST", token, body: e4Move() },
      );
      assert.equal(status, 404);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un movimiento de una partida ajena", async () => {
    const { server, url } = await listen(app());
    try {
      const ana = await register(url, "move-ana@example.com", "Ana");
      const luis = await register(url, "move-luis@example.com", "Luis");
      const created = await request(url, "/api/games", {
        method: "POST",
        token: ana,
        body: createBody(),
      });
      const id = String((created.json.game as Json).id);
      const { status } = await request(url, `/api/games/${id}/moves`, {
        method: "POST",
        token: luis,
        body: e4Move(),
      });
      assert.equal(status, 404);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un movimiento en una partida finalizada", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "finmove@example.com");
      const created = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody(),
      });
      const id = String((created.json.game as Json).id);
      await request(url, `/api/games/${id}/finish`, {
        method: "POST",
        token,
        body: { result: "WHITE_WIN", finalFen: STARTING_FEN },
      });
      const { status } = await request(url, `/api/games/${id}/moves`, {
        method: "POST",
        token,
        body: e4Move(),
      });
      assert.equal(status, 409);
    } finally {
      await closeServer(server);
    }
  });

  it("finaliza una partida y rechaza finalizar dos veces", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "finish@example.com");
      const created = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody(),
      });
      const id = String((created.json.game as Json).id);
      const done = await request(url, `/api/games/${id}/finish`, {
        method: "POST",
        token,
        body: { result: "DRAW", finalFen: FEN_E4 },
      });
      const again = await request(url, `/api/games/${id}/finish`, {
        method: "POST",
        token,
        body: { result: "WHITE_WIN", finalFen: FEN_E4 },
      });
      const game = done.json.game as Json;
      assert.equal(done.status, 200);
      assert.equal(game.status, "FINISHED");
      assert.equal(game.result, "DRAW");
      assert.equal(game.finalFen, FEN_E4);
      assert.equal(game.currentFen, FEN_E4);
      assert.equal(again.status, 409);
    } finally {
      await closeServer(server);
    }
  });

  it("finalizar partida inexistente o ajena responde 404", async () => {
    const { server, url } = await listen(app());
    try {
      const ana = await register(url, "fin-ana@example.com", "Ana");
      const luis = await register(url, "fin-luis@example.com", "Luis");
      const created = await request(url, "/api/games", {
        method: "POST",
        token: ana,
        body: createBody(),
      });
      const id = String((created.json.game as Json).id);
      const missing = await request(
        url,
        "/api/games/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee/finish",
        { method: "POST", token: ana, body: { result: "WHITE_WIN", finalFen: STARTING_FEN } },
      );
      const foreign = await request(url, `/api/games/${id}/finish`, {
        method: "POST",
        token: luis,
        body: { result: "WHITE_WIN", finalFen: STARTING_FEN },
      });
      assert.equal(missing.status, 404);
      assert.equal(foreign.status, 404);
    } finally {
      await closeServer(server);
    }
  });

  it("abandona una partida y rechaza abandonar dos veces", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "abandon@example.com");
      const created = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody(),
      });
      const id = String((created.json.game as Json).id);
      await request(url, `/api/games/${id}/moves`, {
        method: "POST",
        token,
        body: e4Move(),
      });
      const abandoned = await request(url, `/api/games/${id}/abandon`, {
        method: "POST",
        token,
      });
      const again = await request(url, `/api/games/${id}/abandon`, {
        method: "POST",
        token,
      });
      const detail = await request(url, `/api/games/${id}`, { token });
      const game = abandoned.json.game as Json;
      assert.equal(abandoned.status, 200);
      assert.equal(game.status, "ABANDONED");
      assert.equal(game.result, null);
      assert.equal(((detail.json.game as Json).moves as Json[]).length, 1);
      assert.equal(again.status, 409);
    } finally {
      await closeServer(server);
    }
  });

  it("mantiene ply único y cascade al borrar", async () => {
    const repo = new MemoryGameRepository();
    const game = await repo.createGame("user-a", {
      playerColor: "BLACK",
      difficulty: "BEGINNER",
      initialFen: STARTING_FEN,
    });
    const after = await repo.addMove("user-a", game.id, {
      ply: 1,
      moveNumber: 1,
      color: "WHITE",
      from: "e2",
      to: "e4",
      san: "e4",
      uci: "e2e4",
      fenAfter: FEN_E4,
    });
    assert.equal(after.moveCount, 1);
    await assert.rejects(
      () =>
        repo.addMove("user-a", game.id, {
          ply: 1,
          moveNumber: 1,
          color: "WHITE",
          from: "e2",
          to: "e4",
          san: "e4",
          uci: "e2e4",
          fenAfter: FEN_E4,
        }),
      (error: unknown) => error instanceof Error && error.message.includes("ply"),
    );
    await repo.deleteGame(game.id);
    assert.equal(await repo.findMove(game.id, 1), null);
    assert.equal(await repo.getGameForUser("user-a", game.id), null);

    const other = await repo.createGame("user-a", {
      playerColor: "WHITE",
      difficulty: "EASY",
      initialFen: STARTING_FEN,
    });
    await repo.addMove("user-a", other.id, {
      ply: 1,
      moveNumber: 1,
      color: "WHITE",
      from: "e2",
      to: "e4",
      san: "e4",
      uci: "e2e4",
      fenAfter: FEN_E4,
    });
    await repo.deleteGamesForUser("user-a");
    assert.equal(await repo.getGameForUser("user-a", other.id), null);
  });

  it("guarda el segundo movimiento y conserva SAN/UCI", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "second@example.com");
      const created = await request(url, "/api/games", {
        method: "POST",
        token,
        body: createBody({ playerColor: "BLACK", difficulty: "ADVANCED" }),
      });
      const id = String((created.json.game as Json).id);
      await request(url, `/api/games/${id}/moves`, {
        method: "POST",
        token,
        body: e4Move(),
      });
      const second = await request(url, `/api/games/${id}/moves`, {
        method: "POST",
        token,
        body: {
          ply: 2,
          moveNumber: 1,
          color: "BLACK",
          from: "e7",
          to: "e5",
          san: "e5",
          uci: "e7e5",
          fenAfter: FEN_E4_E5,
        },
      });
      const game = second.json.game as Json;
      assert.equal(second.status, 201);
      assert.equal(game.moveCount, 2);
      assert.equal(game.currentFen, FEN_E4_E5);
      assert.equal(game.playerColor, "BLACK");
    } finally {
      await closeServer(server);
    }
  });
});
