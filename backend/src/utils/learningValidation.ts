import { AppError } from "../middleware/errorHandler.js";

const UUID_RE =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const SQUARE_RE = /^[a-h][1-8]$/;

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && Array.isArray(value) === false;
}

export function parseLessonId(value: string): string {
  const id = value.trim();
  if (!UUID_RE.test(id)) {
    throw new AppError("El identificador de lección no es válido.", 400);
  }
  return id;
}

export function parseStepId(value: string): string {
  const id = value.trim();
  if (!UUID_RE.test(id)) {
    throw new AppError("El identificador de paso no es válido.", 400);
  }
  return id;
}

export function parseNonNegativeInt(value: unknown, field: string): number {
  if (typeof value !== "number" || !Number.isInteger(value) || value < 0) {
    throw new AppError(`El campo ${field} no es válido.`, 400);
  }
  return value;
}

export function parseSquare(value: unknown, field: string): string {
  if (typeof value !== "string" || !SQUARE_RE.test(value.trim().toLowerCase())) {
    throw new AppError(`El campo ${field} no es una casilla válida.`, 400);
  }
  return value.trim().toLowerCase();
}

export function parseUpdateProgressBody(body: unknown): {
  currentStep: number;
  completedSteps: number;
} {
  if (!isRecord(body)) {
    throw new AppError("El cuerpo de la solicitud no es válido.", 400);
  }
  return {
    currentStep: parseNonNegativeInt(body.currentStep, "currentStep"),
    completedSteps: parseNonNegativeInt(body.completedSteps, "completedSteps"),
  };
}

export function parseAttemptBody(body: unknown): {
  attemptedFrom: string;
  attemptedTo: string;
  isCorrect: boolean;
} {
  if (!isRecord(body)) {
    throw new AppError("El cuerpo de la solicitud no es válido.", 400);
  }
  if (typeof body.isCorrect !== "boolean") {
    throw new AppError("El campo isCorrect debe ser verdadero o falso.", 400);
  }
  return {
    attemptedFrom: parseSquare(body.attemptedFrom, "attemptedFrom"),
    attemptedTo: parseSquare(body.attemptedTo, "attemptedTo"),
    isCorrect: body.isCorrect,
  };
}
