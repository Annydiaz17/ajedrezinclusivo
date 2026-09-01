import type { NextFunction, Request, Response } from "express";

export class AppError extends Error {
  readonly statusCode: number;

  constructor(message: string, statusCode = 500) {
    super(message);
    this.name = "AppError";
    this.statusCode = statusCode;
  }
}

function redactSecrets(text: string): string {
  return text.replace(/AIza[0-9A-Za-z_-]{10,}/g, "[redacted]");
}

export function notFoundHandler(_req: Request, res: Response): void {
  res.status(404).json({
    error: "Not Found",
    message: "El recurso solicitado no existe.",
  });
}

export function errorHandler(
  err: unknown,
  _req: Request,
  res: Response,
  next: NextFunction,
): void {
  void next;
  const statusCode = err instanceof AppError ? err.statusCode : 500;
  const rawMessage =
    err instanceof AppError
      ? err.message
      : "Error interno del servidor";
  const message = redactSecrets(rawMessage);

  if (!(err instanceof AppError) && process.env.NODE_ENV !== "test") {
    const name = err instanceof Error ? err.name : "Error";
    console.error(JSON.stringify({ status: "error", name, statusCode }));
  }

  const errorLabel =
    statusCode === 503
      ? "Service Unavailable"
      : statusCode >= 500
        ? "Internal Server Error"
        : "Request Error";

  res.status(statusCode).json({
    error: errorLabel,
    message,
  });
}
