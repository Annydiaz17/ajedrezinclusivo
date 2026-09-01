import { AppError } from "../middleware/errorHandler.js";
import type { ChessTutorContext } from "../types/chessTutor.js";
import type { ChessCoachClient } from "./gemini.service.js";

type FakeGeminiOptions = {
  configured?: boolean;
  answer?: string;
  error?: Error;
  delayMs?: number;
  hang?: boolean;
};

/** Doble de prueba. No llama a la API real de Gemini. */
export class FakeGeminiService implements ChessCoachClient {
  isConfigured: boolean;
  answer: string;
  error?: Error;
  delayMs: number;
  hang: boolean;
  lastContext?: ChessTutorContext;
  calls = 0;

  constructor(options: FakeGeminiOptions = {}) {
    this.isConfigured = options.configured ?? true;
    this.answer = options.answer ?? "Tu jugada ocupa el centro y ayuda a desarrollar las piezas.";
    this.error = options.error;
    this.delayMs = options.delayMs ?? 0;
    this.hang = options.hang ?? false;
  }

  async askCoach(context: ChessTutorContext): Promise<{ answer: string }> {
    this.calls += 1;
    this.lastContext = context;

    if (!this.isConfigured) {
      throw new AppError("Gemini no está configurado.", 503);
    }
    if (this.hang) {
      await new Promise(() => undefined);
    }
    if (this.delayMs > 0) {
      await new Promise((resolve) => setTimeout(resolve, this.delayMs));
    }
    if (this.error) {
      throw this.error;
    }
    return { answer: this.answer };
  }
}
