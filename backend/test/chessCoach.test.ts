import assert from "node:assert/strict";
import { createServer, type Server } from "node:http";
import type { AddressInfo } from "node:net";
import { after, before, describe, it } from "node:test";
import { createApp } from "../src/app.js";
import { AppError } from "../src/middleware/errorHandler.js";
import { FakeGeminiService } from "../src/services/fakeGemini.service.js";
import { GeminiService } from "../src/services/gemini.service.js";

process.env.NODE_ENV = "test";

const STARTING_FEN = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1";
const SECRET_KEY = "AIzaSyFakeSecretKeyForTestsOnly12345";

async function listen(app: ReturnType<typeof createApp>): Promise<{ server: Server; url: string }> {
  const server = createServer(app);
  await new Promise<void>((resolve) => {
    server.listen(0, "127.0.0.1", () => resolve());
  });
  const address = server.address() as AddressInfo;
  return { server, url: `http://127.0.0.1:${address.port}` };
}

async function closeServer(server: Server): Promise<void> {
  await new Promise<void>((resolve, reject) => {
    server.close((error) => {
      if (error) {
        reject(error);
        return;
      }
      resolve();
    });
  });
}

type Json = Record<string, unknown>;

async function postCoach(url: string, body: unknown): Promise<{ status: number; json: Json }> {
  const response = await fetch(`${url}/api/ai/chess/coach`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
  const json = (await response.json()) as Json;
  return { status: response.status, json };
}

describe("POST /api/ai/chess/coach", () => {
  it("responde Gemini no está configurado si falta GEMINI_API_KEY", async () => {
    const service = new GeminiService({ apiKey: "" });
    const { server, url } = await listen(createApp({ geminiService: service }));
    try {
      const { status, json } = await postCoach(url, {
        question: "¿Qué es un peón?",
      });
      assert.equal(status, 503);
      assert.equal(json.message, "Gemini no está configurado.");
      assert.doesNotMatch(JSON.stringify(json), /AIza/);
    } finally {
      await closeServer(server);
    }
  });

  it("acepta una solicitud válida y no llama a la API real", async () => {
    const fake = new FakeGeminiService({
      answer: "Un peón avanza de uno en uno y captura en diagonal.",
    });
    const { server, url } = await listen(createApp({ geminiService: fake }));
    try {
      const { status, json } = await postCoach(url, {
        question: "¿Qué es un peón?",
      });
      assert.equal(status, 200);
      assert.equal(json.answer, "Un peón avanza de uno en uno y captura en diagonal.");
      assert.equal(fake.calls, 1);
      assert.equal(fake.lastContext?.question, "¿Qué es un peón?");
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza una pregunta vacía", async () => {
    const fake = new FakeGeminiService();
    const { server, url } = await listen(createApp({ geminiService: fake }));
    try {
      const { status, json } = await postCoach(url, { question: "   " });
      assert.equal(status, 400);
      assert.equal(json.message, "La pregunta no puede estar vacía.");
      assert.equal(fake.calls, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza una pregunta demasiado larga", async () => {
    const fake = new FakeGeminiService();
    const { server, url } = await listen(createApp({ geminiService: fake }));
    try {
      const { status, json } = await postCoach(url, {
        question: "a".repeat(501),
      });
      assert.equal(status, 400);
      assert.equal(json.message, "La pregunta es demasiado larga.");
      assert.equal(fake.calls, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("exige FEN cuando la pregunta analiza la partida", async () => {
    const fake = new FakeGeminiService();
    const { server, url } = await listen(createApp({ geminiService: fake }));
    try {
      const { status, json } = await postCoach(url, {
        question: "¿Por qué mi jugada fue mala?",
      });
      assert.equal(status, 400);
      assert.match(String(json.message), /FEN/);
      assert.equal(fake.calls, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un FEN inválido", async () => {
    const fake = new FakeGeminiService();
    const { server, url } = await listen(createApp({ geminiService: fake }));
    try {
      const { status, json } = await postCoach(url, {
        question: "Explícame esta posición.",
        fen: "esto-no-es-un-fen",
      });
      assert.equal(status, 400);
      assert.equal(json.message, "El FEN no es válido.");
      assert.equal(fake.calls, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("convierte un error de Gemini en mensaje controlado", async () => {
    const fake = new FakeGeminiService({
      error: new Error(`upstream failed key=${SECRET_KEY}`),
    });
    const { server, url } = await listen(createApp({ geminiService: fake }));
    try {
      const { status, json } = await postCoach(url, {
        question: "¿Qué es el enroque?",
      });
      assert.equal(status, 500);
      assert.equal(json.message, "Error interno del servidor");
      assert.doesNotMatch(JSON.stringify(json), /AIza/);
      assert.doesNotMatch(JSON.stringify(json), /SECRET_KEY/);
    } finally {
      await closeServer(server);
    }
  });

  it("no expone la API key ni cuando el servicio está configurado", async () => {
    const service = new GeminiService({
      apiKey: SECRET_KEY,
      generate: async () => {
        throw new Error(`Google auth failed for ${SECRET_KEY}`);
      },
    });
    const { server, url } = await listen(createApp({ geminiService: service }));
    try {
      const { status, json } = await postCoach(url, {
        question: "¿Qué significa jaque?",
      });
      assert.equal(status, 503);
      assert.equal(json.message, "El entrenador no está disponible en este momento.");
      assert.doesNotMatch(JSON.stringify(json), /AIza/);
      assert.doesNotMatch(JSON.stringify(json), new RegExp(SECRET_KEY));
    } finally {
      await closeServer(server);
    }
  });

  it("devuelve timeout controlado si Gemini no responde", async () => {
    const service = new GeminiService({
      apiKey: "test-key",
      timeoutMs: 40,
      generate: async () =>
        new Promise(() => {
          /* hang */
        }),
    });
    const { server, url } = await listen(createApp({ geminiService: service }));
    try {
      const { status, json } = await postCoach(url, {
        question: "¿Qué es un peón?",
      });
      assert.equal(status, 503);
      assert.equal(json.message, "El entrenador tardó demasiado. Inténtalo de nuevo.");
    } finally {
      await closeServer(server);
    }
  });

  it("acepta contexto de partida válido", async () => {
    const fake = new FakeGeminiService({
      answer: "Tu jugada de e2 a e4 es buena porque ocupa el centro.",
    });
    const { server, url } = await listen(createApp({ geminiService: fake }));
    try {
      const { status, json } = await postCoach(url, {
        question: "¿Por qué fue buena mi jugada?",
        fen: STARTING_FEN,
        userColor: "white",
        difficulty: "beginner",
        lastMove: { from: "e2", to: "e4" },
        history: ["e4"],
        gameStatus: "playing",
        engineFacts: {
          lastMoveLegal: true,
          stockfish: {
            bestMove: { from: "g1", to: "f3" },
            evaluation: 0.7,
            depth: 2,
          },
        },
      });
      assert.equal(status, 200);
      assert.equal(
        json.answer,
        "Tu jugada de e2 a e4 es buena porque ocupa el centro.",
      );
      assert.equal(fake.lastContext?.fen, STARTING_FEN);
      assert.equal(fake.lastContext?.engineFacts?.stockfish?.evaluation, 0.7);
    } finally {
      await closeServer(server);
    }
  });
});

describe("GET /api/health con Gemini", () => {
  let server: Server;
  let url: string;

  before(async () => {
    const fake = new FakeGeminiService({
      error: new AppError("El entrenador no está disponible en este momento.", 503),
    });
    const listening = await listen(createApp({ geminiService: fake }));
    server = listening.server;
    url = listening.url;
  });

  after(async () => {
    await closeServer(server);
  });

  it("sigue funcionando si Gemini falla", async () => {
    const failed = await postCoach(url, { question: "¿Qué es un peón?" });
    assert.equal(failed.status, 503);

    const health = await fetch(`${url}/api/health`);
    const json = (await health.json()) as Json;
    assert.equal(health.status, 200);
    assert.equal(json.status, "ok");
    assert.equal(json.service, "ajedrez-inclusivo-api");
  });
});
