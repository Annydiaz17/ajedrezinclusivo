import { GoogleGenAI } from "@google/genai";
import { env } from "../config/env.js";
import { AppError } from "../middleware/errorHandler.js";
import type { ChessTutorContext } from "../types/chessTutor.js";
import {
  CHESS_COACH_SYSTEM_PROMPT,
  buildCoachUserPrompt,
} from "./geminiCoachPrompt.js";

const UNAVAILABLE = "El entrenador no está disponible en este momento.";
const NOT_CONFIGURED = "Gemini no está configurado.";
const MAX_OUTPUT_TOKENS = 400;
const MAX_ANSWER_WORDS = 180;

export type GeminiGenerateParams = {
  model: string;
  contents: string;
  config: {
    systemInstruction: string;
    maxOutputTokens: number;
    temperature: number;
    abortSignal: AbortSignal;
  };
};

export type GeminiGenerateFn = (
  params: GeminiGenerateParams,
) => Promise<{ text?: string | null }>;

export type ChessCoachClient = {
  readonly isConfigured: boolean;
  askCoach(context: ChessTutorContext): Promise<{ answer: string }>;
};

export type GeminiServiceOptions = {
  apiKey?: string;
  model?: string;
  timeoutMs?: number;
  generate?: GeminiGenerateFn;
};

function isAbortError(error: unknown): boolean {
  if (!(error instanceof Error)) {
    return false;
  }
  return error.name === "AbortError" || error.name === "TimeoutError";
}

function sanitizeForSpeech(text: string): string {
  const cleaned = text
    .replace(/#{1,6}\s*/g, "")
    .replace(/\*\*/g, "")
    .replace(/`+/g, "")
    .replace(/^\s*[-*]\s+/gm, "")
    .replace(/\|/g, ", ")
    .replace(/\n{3,}/g, "\n\n")
    .trim();

  const words = cleaned.split(/\s+/).filter(Boolean);
  if (words.length <= MAX_ANSWER_WORDS) {
    return cleaned;
  }

  const cut = words.slice(0, MAX_ANSWER_WORDS).join(" ");
  const sentence = cut.match(/^(.*[.!?])(?:\s|$)/);
  return (sentence?.[1] ?? cut).trim();
}

async function withTimeout<T>(promise: Promise<T>, timeoutMs: number): Promise<T> {
  let timer: ReturnType<typeof setTimeout> | undefined;
  try {
    return await Promise.race([
      promise,
      new Promise<T>((_, reject) => {
        timer = setTimeout(() => {
          reject(new AppError("El entrenador tardó demasiado. Inténtalo de nuevo.", 503));
        }, timeoutMs);
      }),
    ]);
  } finally {
    if (timer) {
      clearTimeout(timer);
    }
  }
}

export class GeminiService implements ChessCoachClient {
  private readonly apiKey: string;
  private readonly model: string;
  private readonly timeoutMs: number;
  private readonly generate: GeminiGenerateFn;
  private inflight = false;

  constructor(options: GeminiServiceOptions = {}) {
    this.apiKey = options.apiKey ?? env.geminiApiKey;
    this.model = options.model ?? env.geminiModel;
    this.timeoutMs = options.timeoutMs ?? env.geminiTimeoutMs;
    this.generate = options.generate ?? this.createSdkGenerate();
  }

  get isConfigured(): boolean {
    return this.apiKey.trim().length > 0;
  }

  async askCoach(context: ChessTutorContext): Promise<{ answer: string }> {
    if (!this.isConfigured) {
      throw new AppError(NOT_CONFIGURED, 503);
    }
    if (this.inflight) {
      throw new AppError("El entrenador está ocupado. Inténtalo en unos segundos.", 429);
    }

    this.inflight = true;
    const started = Date.now();
    const abort = AbortSignal.timeout(this.timeoutMs);

    try {
      const response = await withTimeout(
        this.generate({
          model: this.model,
          contents: buildCoachUserPrompt(context),
          config: {
            systemInstruction: CHESS_COACH_SYSTEM_PROMPT,
            maxOutputTokens: MAX_OUTPUT_TOKENS,
            temperature: 0.3,
            abortSignal: abort,
          },
        }),
        this.timeoutMs,
      );

      const answer = sanitizeForSpeech(response.text ?? "");
      if (!answer) {
        throw new AppError(UNAVAILABLE, 503);
      }

      this.logStatus("ok", Date.now() - started);
      return { answer };
    } catch (error) {
      if (error instanceof AppError) {
        this.logStatus("error", Date.now() - started, error.statusCode === 429 ? "busy" : "handled");
        throw error;
      }
      if (isAbortError(error)) {
        this.logStatus("error", Date.now() - started, "timeout");
        throw new AppError("El entrenador tardó demasiado. Inténtalo de nuevo.", 503);
      }
      this.logStatus("error", Date.now() - started, "upstream");
      throw new AppError(UNAVAILABLE, 503);
    } finally {
      this.inflight = false;
    }
  }

  private createSdkGenerate(): GeminiGenerateFn {
    if (!this.isConfigured) {
      return async () => {
        throw new AppError(NOT_CONFIGURED, 503);
      };
    }

    const client = new GoogleGenAI({ apiKey: this.apiKey });
    return async (params) => {
      const response = await client.models.generateContent({
        model: params.model,
        contents: params.contents,
        config: params.config,
      });
      return { text: response.text };
    };
  }

  private logStatus(status: "ok" | "error", durationMs: number, reason?: string): void {
    if (process.env.NODE_ENV === "test") {
      return;
    }
    console.log(
      JSON.stringify({
        endpoint: "POST /api/ai/chess/coach",
        durationMs,
        status,
        ...(reason ? { reason } : {}),
      }),
    );
  }
}
