import assert from "node:assert/strict";
import { createServer, type Server } from "node:http";
import type { AddressInfo } from "node:net";
import { describe, it } from "node:test";
import { createApp } from "../src/app.js";
import { MemoryGameRepository } from "../src/repositories/memoryGameRepository.js";
import { MemoryUserRepository } from "../src/repositories/memoryUserRepository.js";
import { JoseJwtService } from "../src/services/jwt.service.js";
import { STARTING_FEN } from "../src/types/game.js";
import { computeGameStatistics, percent } from "../src/types/gameStatistics.js";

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

function app() {
  return createApp({
    userRepository: new MemoryUserRepository(),
    gameRepository: new MemoryGameRepository(),
    jwtService: jwt,
  });
}

async function register(url: string, email: string): Promise<string> {
  const { json } = await request(url, "/api/auth/register", {
    method: "POST",
    body: { email, password: "secreto12", displayName: "Ana" },
  });
  return String(json.accessToken);
}

async function createGame(
  url: string,
  token: string,
  playerColor: "WHITE" | "BLACK" = "WHITE",
): Promise<string> {
  const created = await request(url, "/api/games", {
    method: "POST",
    token,
    body: {
      playerColor,
      difficulty: "BEGINNER",
      initialFen: STARTING_FEN,
    },
  });
  return String((created.json.game as Json).id);
}

async function addMoves(url: string, token: string, id: string, count: number) {
  if (count >= 1) {
    await request(url, `/api/games/${id}/moves`, {
      method: "POST",
      token,
      body: {
        ply: 1,
        moveNumber: 1,
        color: "WHITE",
        from: "e2",
        to: "e4",
        san: "e4",
        uci: "e2e4",
        fenAfter: FEN_E4,
      },
    });
  }
  if (count >= 2) {
    await request(url, `/api/games/${id}/moves`, {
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
  }
}

async function finish(
  url: string,
  token: string,
  id: string,
  result: "WHITE_WIN" | "BLACK_WIN" | "DRAW",
) {
  await request(url, `/api/games/${id}/finish`, {
    method: "POST",
    token,
    body: { result, finalFen: FEN_E4 },
  });
}

describe("estadísticas de partidas", () => {
  it("exige JWT", async () => {
    const { server, url } = await listen(app());
    try {
      const { status } = await request(url, "/api/games/statistics");
      assert.equal(status, 401);
    } finally {
      await closeServer(server);
    }
  });

  it("usuario sin partidas devuelve ceros", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "stats0@example.com");
      const { status, json } = await request(url, "/api/games/statistics", { token });
      const statistics = json.statistics as Json;
      assert.equal(status, 200);
      assert.equal(statistics.totalGames, 0);
      assert.equal(statistics.wins, 0);
      assert.equal(statistics.losses, 0);
      assert.equal(statistics.draws, 0);
      assert.equal(statistics.abandoned, 0);
      assert.equal(statistics.winRate, 0);
      assert.equal(statistics.lossRate, 0);
      assert.equal(statistics.drawRate, 0);
      assert.equal(statistics.totalMoves, 0);
      assert.equal(statistics.averageMoves, 0);
      assert.equal(statistics.longestGameMoves, 0);
      assert.equal(statistics.shortestGameMoves, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("cuenta una victoria como blancas", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "statswin@example.com");
      const id = await createGame(url, token, "WHITE");
      await addMoves(url, token, id, 1);
      await finish(url, token, id, "WHITE_WIN");
      const { json } = await request(url, "/api/games/statistics", { token });
      const statistics = json.statistics as Json;
      const white = statistics.white as Json;
      assert.equal(statistics.totalGames, 1);
      assert.equal(statistics.wins, 1);
      assert.equal(statistics.losses, 0);
      assert.equal(statistics.winRate, 100);
      assert.equal(white.games, 1);
      assert.equal(white.wins, 1);
      assert.equal(white.winRate, 100);
    } finally {
      await closeServer(server);
    }
  });

  it("cuenta una derrota como blancas", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "statsloss@example.com");
      const id = await createGame(url, token, "WHITE");
      await finish(url, token, id, "BLACK_WIN");
      const { json } = await request(url, "/api/games/statistics", { token });
      const statistics = json.statistics as Json;
      assert.equal(statistics.totalGames, 1);
      assert.equal(statistics.wins, 0);
      assert.equal(statistics.losses, 1);
      assert.equal(statistics.lossRate, 100);
    } finally {
      await closeServer(server);
    }
  });

  it("cuenta un empate", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "statsdraw@example.com");
      const id = await createGame(url, token, "WHITE");
      await finish(url, token, id, "DRAW");
      const { json } = await request(url, "/api/games/statistics", { token });
      const statistics = json.statistics as Json;
      assert.equal(statistics.draws, 1);
      assert.equal(statistics.drawRate, 100);
      assert.equal(statistics.wins, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("no cuenta partidas en curso como resultado", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "statsactive@example.com");
      await createGame(url, token, "WHITE");
      const { json } = await request(url, "/api/games/statistics", { token });
      const statistics = json.statistics as Json;
      assert.equal(statistics.totalGames, 0);
      assert.equal(statistics.wins, 0);
      assert.equal(statistics.abandoned, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("cuenta abandonos aparte y no como derrota", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "statsab@example.com");
      const id = await createGame(url, token, "WHITE");
      await addMoves(url, token, id, 1);
      await request(url, `/api/games/${id}/abandon`, { method: "POST", token, body: {} });
      const { json } = await request(url, "/api/games/statistics", { token });
      const statistics = json.statistics as Json;
      assert.equal(statistics.abandoned, 1);
      assert.equal(statistics.totalGames, 0);
      assert.equal(statistics.losses, 0);
      assert.equal(statistics.totalMoves, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("agrega varias partidas y calcula porcentajes", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "statsmany@example.com");
      const win = await createGame(url, token, "WHITE");
      await addMoves(url, token, win, 2);
      await finish(url, token, win, "WHITE_WIN");
      const loss = await createGame(url, token, "WHITE");
      await addMoves(url, token, loss, 1);
      await finish(url, token, loss, "BLACK_WIN");
      const draw = await createGame(url, token, "BLACK");
      await finish(url, token, draw, "DRAW");
      const { json } = await request(url, "/api/games/statistics", { token });
      const statistics = json.statistics as Json;
      assert.equal(statistics.totalGames, 3);
      assert.equal(statistics.wins, 1);
      assert.equal(statistics.losses, 1);
      assert.equal(statistics.draws, 1);
      assert.equal(statistics.winRate, 33);
      assert.equal(statistics.lossRate, 33);
      assert.equal(statistics.drawRate, 33);
      assert.equal(statistics.totalMoves, 3);
      assert.equal(statistics.averageMoves, 1);
      assert.equal(statistics.longestGameMoves, 2);
      assert.equal(statistics.shortestGameMoves, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("separa estadísticas de blancas y negras", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "statscolor@example.com");
      const whiteWin = await createGame(url, token, "WHITE");
      await finish(url, token, whiteWin, "WHITE_WIN");
      const blackWin = await createGame(url, token, "BLACK");
      await finish(url, token, blackWin, "BLACK_WIN");
      const blackLoss = await createGame(url, token, "BLACK");
      await finish(url, token, blackLoss, "WHITE_WIN");
      const { json } = await request(url, "/api/games/statistics", { token });
      const statistics = json.statistics as Json;
      const white = statistics.white as Json;
      const black = statistics.black as Json;
      assert.equal(statistics.wins, 2);
      assert.equal(statistics.losses, 1);
      assert.equal(white.games, 1);
      assert.equal(white.wins, 1);
      assert.equal(white.winRate, 100);
      assert.equal(black.games, 2);
      assert.equal(black.wins, 1);
      assert.equal(black.losses, 1);
      assert.equal(black.winRate, 50);
    } finally {
      await closeServer(server);
    }
  });

  it("no mezcla estadísticas entre usuarios", async () => {
    const { server, url } = await listen(app());
    try {
      const ana = await register(url, "statsa@example.com");
      const luis = await register(url, "statsb@example.com");
      const id = await createGame(url, ana, "WHITE");
      await finish(url, ana, id, "WHITE_WIN");
      const ofLuis = await request(url, "/api/games/statistics", { token: luis });
      const ofAna = await request(url, "/api/games/statistics", { token: ana });
      assert.equal((ofLuis.json.statistics as Json).totalGames, 0);
      assert.equal((ofAna.json.statistics as Json).wins, 1);
    } finally {
      await closeServer(server);
    }
  });

  it("percent es 0 si el denominador es 0", () => {
    assert.equal(percent(1, 0), 0);
    assert.equal(percent(0, 0), 0);
    assert.equal(percent(1, 2), 50);
  });

  it("FINISHED sin resultado no se cuenta como victoria ni derrota", () => {
    const statistics = computeGameStatistics([
      {
        status: "FINISHED",
        result: null,
        playerColor: "WHITE",
        moveCount: 4,
      },
    ]);
    assert.equal(statistics.totalGames, 1);
    assert.equal(statistics.wins, 0);
    assert.equal(statistics.losses, 0);
    assert.equal(statistics.draws, 0);
    assert.equal(statistics.totalMoves, 4);
  });
});
