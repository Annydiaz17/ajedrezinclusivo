import assert from "node:assert/strict";
import { createServer, type Server } from "node:http";
import type { AddressInfo } from "node:net";
import { describe, it } from "node:test";
import { createApp } from "../src/app.js";
import { MemoryLearningRepository } from "../src/repositories/memoryLearningRepository.js";
import { MemoryUserRepository } from "../src/repositories/memoryUserRepository.js";
import { MemoryGameRepository } from "../src/repositories/memoryGameRepository.js";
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
    gameRepository: new MemoryGameRepository(),
    learningRepository: new MemoryLearningRepository(),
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

async function publishedLesson(url: string, slug = "introduccion-al-ajedrez") {
  const { json } = await request(url, "/api/learning/lessons");
  const lessons = json.lessons as Json[];
  const lesson = lessons.find((item) => item.slug === slug);
  assert.ok(lesson, `no se encontró ${slug}`);
  return lesson;
}

async function lessonDetail(url: string, id: string) {
  const { json } = await request(url, `/api/learning/lessons/${id}`);
  return json.lesson as Json;
}

describe("sistema educativo", () => {
  it("lista solo lecciones públicas", async () => {
    const { server, url } = await listen(app());
    try {
      const { status, json } = await request(url, "/api/learning/lessons");
      const lessons = json.lessons as Json[];
      assert.equal(status, 200);
      assert.equal(lessons.length, 3);
      assert.deepEqual(
        lessons.map((item) => item.slug),
        [
          "introduccion-al-ajedrez",
          "las-piezas",
          "movimiento-del-caballo",
        ],
      );
      assert.equal(
        lessons.every((item) => item.isPublished === true),
        true,
      );
      assert.equal(
        lessons.some((item) => item.slug === "borrador-interno"),
        false,
      );
    } finally {
      await closeServer(server);
    }
  });

  it("devuelve el detalle de una lección con pasos", async () => {
    const { server, url } = await listen(app());
    try {
      const listed = await publishedLesson(url);
      const { status, json } = await request(url, `/api/learning/lessons/${listed.id}`);
      const lesson = json.lesson as Json;
      const steps = lesson.steps as Json[];
      assert.equal(status, 200);
      assert.equal(lesson.slug, "introduccion-al-ajedrez");
      assert.ok(Array.isArray(steps));
      assert.ok(steps.length >= 2);
      assert.equal(steps[0].order, 1);
    } finally {
      await closeServer(server);
    }
  });

  it("lección inexistente responde 404", async () => {
    const { server, url } = await listen(app());
    try {
      const { status } = await request(
        url,
        "/api/learning/lessons/00000000-0000-4000-8000-000000000000",
      );
      assert.equal(status, 404);
    } finally {
      await closeServer(server);
    }
  });

  it("usuario sin autenticación no puede consultar progreso", async () => {
    const { server, url } = await listen(app());
    try {
      const listed = await publishedLesson(url);
      const unauthList = await request(url, "/api/learning/progress");
      const unauthOne = await request(url, `/api/learning/lessons/${listed.id}/progress`);
      assert.equal(unauthList.status, 401);
      assert.equal(unauthOne.status, 401);
    } finally {
      await closeServer(server);
    }
  });

  it("inicia progreso", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn1@example.com");
      const listed = await publishedLesson(url);
      const { status, json } = await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const progress = json.progress as Json;
      assert.equal(status, 200);
      assert.equal(progress.status, "IN_PROGRESS");
      assert.equal(progress.lessonId, listed.id);
      assert.equal("userId" in progress, false);
    } finally {
      await closeServer(server);
    }
  });

  it("iniciar dos veces no duplica", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn2@example.com");
      const listed = await publishedLesson(url);
      const first = await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const second = await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const a = first.json.progress as Json;
      const b = second.json.progress as Json;
      assert.equal(first.status, 200);
      assert.equal(second.status, 200);
      assert.equal(a.id, b.id);
    } finally {
      await closeServer(server);
    }
  });

  it("obtiene progreso", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn3@example.com");
      const listed = await publishedLesson(url);
      const pending = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        token,
      });
      assert.equal(pending.status, 200);
      assert.equal((pending.json.progress as Json).status, "NOT_STARTED");
      await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const started = await request(url, `/api/learning/progress`, { token });
      const items = started.json.progress as Json[];
      assert.equal(started.status, 200);
      assert.equal(items.length, 1);
      assert.equal(items[0].status, "IN_PROGRESS");
    } finally {
      await closeServer(server);
    }
  });

  it("actualiza progreso", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn4@example.com");
      const listed = await publishedLesson(url);
      await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const { status, json } = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        method: "PUT",
        token,
        body: { currentStep: 2, completedSteps: 1 },
      });
      const progress = json.progress as Json;
      assert.equal(status, 200);
      assert.equal(progress.currentStep, 2);
      assert.equal(progress.completedSteps, 1);
    } finally {
      await closeServer(server);
    }
  });

  it("valores inválidos rechazados", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn5@example.com");
      const listed = await publishedLesson(url);
      await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const negative = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        method: "PUT",
        token,
        body: { currentStep: -1, completedSteps: 0 },
      });
      const tooHigh = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        method: "PUT",
        token,
        body: { currentStep: 99, completedSteps: 0 },
      });
      assert.equal(negative.status, 400);
      assert.equal(tooHigh.status, 400);
    } finally {
      await closeServer(server);
    }
  });

  it("completa lección", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn6@example.com");
      const listed = await publishedLesson(url);
      const { status, json } = await request(url, `/api/learning/lessons/${listed.id}/complete`, {
        method: "POST",
        token,
        body: {},
      });
      const progress = json.progress as Json;
      assert.equal(status, 200);
      assert.equal(progress.status, "COMPLETED");
      assert.ok(progress.completedAt);
    } finally {
      await closeServer(server);
    }
  });

  it("registra ejercicio", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn7@example.com");
      const listed = await publishedLesson(url, "movimiento-del-caballo");
      const detail = await lessonDetail(url, String(listed.id));
      const steps = detail.steps as Json[];
      const exercise = steps.find((step) => step.type === "EXERCISE");
      assert.ok(exercise);
      await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const { status, json } = await request(
        url,
        `/api/learning/lessons/${listed.id}/steps/${exercise.id}/attempt`,
        {
          method: "POST",
          token,
          body: { attemptedFrom: "g1", attemptedTo: "f3", isCorrect: true },
        },
      );
      const attempt = json.attempt as Json;
      assert.equal(status, 201);
      assert.equal(attempt.attemptedFrom, "g1");
      assert.equal(attempt.attemptedTo, "f3");
      assert.equal(attempt.isCorrect, true);
      assert.equal("progressId" in attempt, false);
    } finally {
      await closeServer(server);
    }
  });

  it("incrementa el contador de aciertos", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn8@example.com");
      const listed = await publishedLesson(url, "movimiento-del-caballo");
      const detail = await lessonDetail(url, String(listed.id));
      const exercise = (detail.steps as Json[]).find((step) => step.type === "EXERCISE")!;
      await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const { json } = await request(
        url,
        `/api/learning/lessons/${listed.id}/steps/${exercise.id}/attempt`,
        {
          method: "POST",
          token,
          body: { attemptedFrom: "g1", attemptedTo: "f3", isCorrect: true },
        },
      );
      const progress = json.progress as Json;
      assert.equal(progress.correctExercises, 1);
      assert.equal(progress.incorrectExercises, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("incrementa el contador de errores", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn9@example.com");
      const listed = await publishedLesson(url, "movimiento-del-caballo");
      const detail = await lessonDetail(url, String(listed.id));
      const exercise = (detail.steps as Json[]).find((step) => step.type === "EXERCISE")!;
      await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const { json } = await request(
        url,
        `/api/learning/lessons/${listed.id}/steps/${exercise.id}/attempt`,
        {
          method: "POST",
          token,
          body: { attemptedFrom: "g1", attemptedTo: "e2", isCorrect: false },
        },
      );
      const progress = json.progress as Json;
      assert.equal(progress.correctExercises, 0);
      assert.equal(progress.incorrectExercises, 1);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un paso que no pertenece a la lección", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn10@example.com");
      const intro = await publishedLesson(url, "introduccion-al-ajedrez");
      const knight = await publishedLesson(url, "movimiento-del-caballo");
      const knightDetail = await lessonDetail(url, String(knight.id));
      const exercise = (knightDetail.steps as Json[]).find((step) => step.type === "EXERCISE")!;
      await request(url, `/api/learning/lessons/${intro.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const { status } = await request(
        url,
        `/api/learning/lessons/${intro.id}/steps/${exercise.id}/attempt`,
        {
          method: "POST",
          token,
          body: { attemptedFrom: "g1", attemptedTo: "f3", isCorrect: true },
        },
      );
      assert.equal(status, 404);
    } finally {
      await closeServer(server);
    }
  });

  it("usuario A no puede acceder al progreso de B", async () => {
    const { server, url } = await listen(app());
    try {
      const tokenA = await register(url, "learnA@example.com");
      const tokenB = await register(url, "learnB@example.com");
      const listed = await publishedLesson(url);
      await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token: tokenA,
        body: {},
      });
      const ofB = await request(url, "/api/learning/progress", { token: tokenB });
      const ofA = await request(url, "/api/learning/progress", { token: tokenA });
      const itemsB = ofB.json.progress as Json[];
      const itemsA = ofA.json.progress as Json[];
      assert.equal(ofB.status, 200);
      assert.equal(itemsB.length, 0);
      assert.equal(itemsA.length, 1);
      const lessonB = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        token: tokenB,
      });
      assert.equal((lessonB.json.progress as Json).status, "NOT_STARTED");
    } finally {
      await closeServer(server);
    }
  });

  it("progreso inexistente al actualizar responde 404", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn11@example.com");
      const listed = await publishedLesson(url);
      const missing = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        method: "PUT",
        token,
        body: { currentStep: 1, completedSteps: 0 },
      });
      assert.equal(missing.status, 404);
    } finally {
      await closeServer(server);
    }
  });

  it("actualizar dos veces el mismo cuerpo es idempotente", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn12@example.com");
      const listed = await publishedLesson(url);
      await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const first = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        method: "PUT",
        token,
        body: { currentStep: 2, completedSteps: 1 },
      });
      const second = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        method: "PUT",
        token,
        body: { currentStep: 2, completedSteps: 1 },
      });
      const a = first.json.progress as Json;
      const b = second.json.progress as Json;
      assert.equal(first.status, 200);
      assert.equal(second.status, 200);
      assert.equal(a.id, b.id);
      assert.equal(b.currentStep, 2);
      assert.equal(b.completedSteps, 1);
    } finally {
      await closeServer(server);
    }
  });

  it("updatedAt está presente y avanza al actualizar", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn13@example.com");
      const listed = await publishedLesson(url);
      const started = await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const first = started.json.progress as Json;
      assert.equal(typeof first.updatedAt, "string");
      await new Promise((resolve) => setTimeout(resolve, 5));
      const updated = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        method: "PUT",
        token,
        body: { currentStep: 2, completedSteps: 1 },
      });
      const second = updated.json.progress as Json;
      assert.equal(updated.status, 200);
      assert.equal(typeof second.updatedAt, "string");
      assert.ok(String(second.updatedAt) >= String(first.updatedAt));
    } finally {
      await closeServer(server);
    }
  });

  it("completar dos veces no duplica ni reinicia", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn14@example.com");
      const listed = await publishedLesson(url);
      const first = await request(url, `/api/learning/lessons/${listed.id}/complete`, {
        method: "POST",
        token,
        body: {},
      });
      const second = await request(url, `/api/learning/lessons/${listed.id}/complete`, {
        method: "POST",
        token,
        body: {},
      });
      const a = first.json.progress as Json;
      const b = second.json.progress as Json;
      assert.equal(first.status, 200);
      assert.equal(second.status, 200);
      assert.equal(a.id, b.id);
      assert.equal(b.status, "COMPLETED");
      assert.equal(a.completedAt, b.completedAt);
    } finally {
      await closeServer(server);
    }
  });

  it("mantiene progreso independiente por lección", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn15@example.com");
      const intro = await publishedLesson(url, "introduccion-al-ajedrez");
      const pieces = await publishedLesson(url, "las-piezas");
      await request(url, `/api/learning/lessons/${intro.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      await request(url, `/api/learning/lessons/${pieces.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      await request(url, `/api/learning/lessons/${intro.id}/progress`, {
        method: "PUT",
        token,
        body: { currentStep: 2, completedSteps: 1 },
      });
      const listed = await request(url, "/api/learning/progress", { token });
      const items = listed.json.progress as Json[];
      assert.equal(listed.status, 200);
      assert.equal(items.length, 2);
      const introProgress = items.find((item) => item.lessonId === intro.id);
      const piecesProgress = items.find((item) => item.lessonId === pieces.id);
      assert.equal(introProgress?.completedSteps, 1);
      assert.equal(piecesProgress?.completedSteps, 0);
    } finally {
      await closeServer(server);
    }
  });

  it("usuario A no puede actualizar el progreso de B", async () => {
    const { server, url } = await listen(app());
    try {
      const tokenA = await register(url, "learnA2@example.com");
      const tokenB = await register(url, "learnB2@example.com");
      const listed = await publishedLesson(url);
      await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token: tokenA,
        body: {},
      });
      await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        method: "PUT",
        token: tokenA,
        body: { currentStep: 2, completedSteps: 1 },
      });
      const putB = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        method: "PUT",
        token: tokenB,
        body: { currentStep: 1, completedSteps: 0 },
      });
      assert.equal(putB.status, 404);
      const ofA = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        token: tokenA,
      });
      assert.equal((ofA.json.progress as Json).completedSteps, 1);
      assert.equal((ofA.json.progress as Json).currentStep, 2);
    } finally {
      await closeServer(server);
    }
  });

  it("rechaza un cuerpo de progreso incompleto", async () => {
    const { server, url } = await listen(app());
    try {
      const token = await register(url, "learn16@example.com");
      const listed = await publishedLesson(url);
      await request(url, `/api/learning/lessons/${listed.id}/start`, {
        method: "POST",
        token,
        body: {},
      });
      const missing = await request(url, `/api/learning/lessons/${listed.id}/progress`, {
        method: "PUT",
        token,
        body: { currentStep: 1 },
      });
      assert.equal(missing.status, 400);
    } finally {
      await closeServer(server);
    }
  });
});
