import { AppError } from "../middleware/errorHandler.js";
import { isPlausibleFen } from "./fen.js";
import {
  GAME_DIFFICULTIES,
  GAME_RESULTS,
  PLAYER_COLORS,
  type CreateMoveInput,
  type GameDifficulty,
  type GameResult,
  type PlayerColor,
} from "../types/game.js";

export const MAX_FEN_LENGTH = 128;
export const MAX_SAN_LENGTH = 16;
export const MAX_PAGE_LIMIT = 50;
export const DEFAULT_PAGE_LIMIT = 20;

const UUID_RE =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const SQUARE_RE = /^[a-h][1-8]$/;
const UCI_RE = /^[a-h][1-8][a-h][1-8][qrbn]?$/;
const PIECE_RE = /^[prnbqkPRNBQK]$/;
const PROMO_RE = /^[qrbn]$/;

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && Array.isArray(value) === false;
}

export function parseGameId(value: string): string {
  const id = value.trim();
  if (!UUID_RE.test(id)) {
    throw new AppError("El identificador de partida no es válido.", 400);
  }
  return id;
}

function readString(data: Record<string, unknown>, field: string): string {
  const value = data[field];
  if (typeof value !== "string" || value.trim().length === 0) {
    throw new AppError(`El campo ${field} no es válido.`, 400);
  }
  return value.trim();
}

function parseFen(value: unknown, field: string): string {
  if (typeof value !== "string") {
    throw new AppError(`El campo ${field} no es válido.`, 400);
  }
  const fen = value.trim();
  if (fen.length === 0 || fen.length > MAX_FEN_LENGTH || !isPlausibleFen(fen)) {
    throw new AppError(`El campo ${field} no es un FEN válido.`, 400);
  }
  return fen;
}

function parseColor(value: unknown, field: string): PlayerColor {
  if (typeof value !== "string" || !(PLAYER_COLORS as readonly string[]).includes(value)) {
    throw new AppError(`El campo ${field} no es válido.`, 400);
  }
  return value as PlayerColor;
}

function parseDifficulty(value: unknown): GameDifficulty {
  if (
    typeof value !== "string" ||
    !(GAME_DIFFICULTIES as readonly string[]).includes(value)
  ) {
    throw new AppError("La dificultad no es válida.", 400);
  }
  return value as GameDifficulty;
}

function parsePositiveInt(value: unknown, field: string): number {
  if (typeof value !== "number" || !Number.isInteger(value) || value < 1) {
    throw new AppError(`El campo ${field} no es válido.`, 400);
  }
  return value;
}

function parseSquare(value: unknown, field: string): string {
  if (typeof value !== "string" || !SQUARE_RE.test(value.trim().toLowerCase())) {
    throw new AppError(`El campo ${field} no es una casilla válida.`, 400);
  }
  return value.trim().toLowerCase();
}

export function parseCreateGameBody(body: unknown): {
  playerColor: PlayerColor;
  difficulty: GameDifficulty;
  initialFen: string;
} {
  if (!isRecord(body)) {
    throw new AppError("El cuerpo de la solicitud no es válido.", 400);
  }
  return {
    playerColor: parseColor(body.playerColor, "playerColor"),
    difficulty: parseDifficulty(body.difficulty),
    initialFen: parseFen(body.initialFen, "initialFen"),
  };
}

export function parseCreateMoveBody(body: unknown): CreateMoveInput {
  if (!isRecord(body)) {
    throw new AppError("El cuerpo de la solicitud no es válido.", 400);
  }
  const from = parseSquare(body.from, "from");
  const to = parseSquare(body.to, "to");
  const uci = readString(body, "uci").toLowerCase();
  if (!UCI_RE.test(uci)) {
    throw new AppError("El campo uci no es válido.", 400);
  }
  if (uci.slice(0, 2) !== from || uci.slice(2, 4) !== to) {
    throw new AppError("UCI no coincide con from y to.", 400);
  }
  const san = readString(body, "san");
  if (san.length > MAX_SAN_LENGTH) {
    throw new AppError("El campo san no es válido.", 400);
  }

  let promotion: string | null = null;
  if (body.promotion !== undefined && body.promotion !== null && body.promotion !== "") {
    if (typeof body.promotion !== "string" || !PROMO_RE.test(body.promotion.toLowerCase())) {
      throw new AppError("El campo promotion no es válido.", 400);
    }
    promotion = body.promotion.toLowerCase();
  }
  if (uci.length === 5) {
    promotion = uci[4];
  }

  let capturedPiece: string | null = null;
  if (body.capturedPiece !== undefined && body.capturedPiece !== null && body.capturedPiece !== "") {
    if (typeof body.capturedPiece !== "string" || !PIECE_RE.test(body.capturedPiece)) {
      throw new AppError("El campo capturedPiece no es válido.", 400);
    }
    capturedPiece = body.capturedPiece;
  }

  let isCheck: boolean | null = null;
  if (body.isCheck !== undefined && body.isCheck !== null) {
    if (typeof body.isCheck !== "boolean") {
      throw new AppError("El campo isCheck no es válido.", 400);
    }
    isCheck = body.isCheck;
  }
  let isCheckmate: boolean | null = null;
  if (body.isCheckmate !== undefined && body.isCheckmate !== null) {
    if (typeof body.isCheckmate !== "boolean") {
      throw new AppError("El campo isCheckmate no es válido.", 400);
    }
    isCheckmate = body.isCheckmate;
  }

  return {
    ply: parsePositiveInt(body.ply, "ply"),
    moveNumber: parsePositiveInt(body.moveNumber, "moveNumber"),
    color: parseColor(body.color, "color"),
    from,
    to,
    san,
    uci,
    fenAfter: parseFen(body.fenAfter, "fenAfter"),
    capturedPiece,
    promotion,
    isCheck,
    isCheckmate,
  };
}

export function parseFinishBody(body: unknown): {
  result: GameResult;
  finalFen: string;
} {
  if (!isRecord(body)) {
    throw new AppError("El cuerpo de la solicitud no es válido.", 400);
  }
  if (typeof body.result !== "string" || !(GAME_RESULTS as readonly string[]).includes(body.result)) {
    throw new AppError("El resultado no es válido.", 400);
  }
  return {
    result: body.result as GameResult,
    finalFen: parseFen(body.finalFen, "finalFen"),
  };
}

export function parsePagination(query: Record<string, unknown>): {
  page: number;
  limit: number;
} {
  const page = parseOptionalPositive(query.page, "page", 1);
  const limit = parseOptionalPositive(query.limit, "limit", DEFAULT_PAGE_LIMIT);
  if (limit > MAX_PAGE_LIMIT) {
    throw new AppError("El límite de paginación es demasiado alto.", 400);
  }
  return { page, limit };
}

function parseOptionalPositive(
  value: unknown,
  field: string,
  fallback: number,
): number {
  if (value === undefined || value === null || value === "") {
    return fallback;
  }
  const raw = Array.isArray(value) ? value[0] : value;
  const num = typeof raw === "number" ? raw : Number(String(raw));
  if (!Number.isInteger(num) || num < 1) {
    throw new AppError(`El campo ${field} no es válido.`, 400);
  }
  return num;
}

export function expectedMoveNumber(ply: number): number {
  return Math.ceil(ply / 2);
}

export function expectedMoveColor(ply: number): PlayerColor {
  return ply % 2 === 1 ? "WHITE" : "BLACK";
}
