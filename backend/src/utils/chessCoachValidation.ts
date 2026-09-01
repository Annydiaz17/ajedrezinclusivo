import type {
  ChessTutorContext,
  ChessTutorDifficulty,
  ChessTutorGameStatus,
  ChessTutorUserColor,
  EngineFacts,
} from "../types/chessTutor.js";
import { AppError } from "../middleware/errorHandler.js";
import { isPlausibleFen, questionNeedsPosition } from "./fen.js";

export const MAX_QUESTION_LENGTH = 500;
export const MAX_HISTORY_MOVES = 40;
export const MAX_SAN_LENGTH = 16;
export const MAX_FEN_LENGTH = 128;

const SQUARE = /^[a-h][1-8]$/;
const USER_COLORS = new Set<ChessTutorUserColor>(["white", "black"]);
const DIFFICULTIES = new Set<ChessTutorDifficulty>([
  "beginner",
  "easy",
  "intermediate",
  "advanced",
]);
const STATUSES = new Set<ChessTutorGameStatus>([
  "playing",
  "check",
  "checkmate",
  "stalemate",
  "draw",
]);

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function readOptionalString(value: unknown, field: string): string | undefined {
  if (value === undefined || value === null || value === "") {
    return undefined;
  }
  if (typeof value !== "string") {
    throw new AppError(`El campo ${field} debe ser texto.`, 400);
  }
  return value.trim();
}

function parseSquare(value: unknown, field: string): string {
  if (typeof value !== "string" || !SQUARE.test(value.trim().toLowerCase())) {
    throw new AppError(`El campo ${field} no es una casilla válida.`, 400);
  }
  return value.trim().toLowerCase();
}

function parseLastMove(value: unknown): ChessTutorContext["lastMove"] {
  if (value === undefined || value === null) {
    return undefined;
  }
  if (!isRecord(value)) {
    throw new AppError("lastMove debe ser un objeto con from y to.", 400);
  }
  return {
    from: parseSquare(value.from, "lastMove.from"),
    to: parseSquare(value.to, "lastMove.to"),
  };
}

function parseHistory(value: unknown): string[] | undefined {
  if (value === undefined || value === null) {
    return undefined;
  }
  if (!Array.isArray(value)) {
    throw new AppError("history debe ser una lista de movimientos.", 400);
  }
  if (value.length > MAX_HISTORY_MOVES) {
    throw new AppError("El historial es demasiado largo.", 400);
  }
  return value.map((item, index) => {
    if (typeof item !== "string" || item.trim().length === 0) {
      throw new AppError(`history[${index}] no es válido.`, 400);
    }
    const move = item.trim();
    if (move.length > MAX_SAN_LENGTH) {
      throw new AppError(`history[${index}] es demasiado largo.`, 400);
    }
    return move;
  });
}

function parseEngineFacts(value: unknown): EngineFacts | undefined {
  if (value === undefined || value === null) {
    return undefined;
  }
  if (!isRecord(value)) {
    throw new AppError("engineFacts debe ser un objeto.", 400);
  }

  const facts: EngineFacts = {};

  if (value.lastMoveLegal !== undefined) {
    if (typeof value.lastMoveLegal !== "boolean") {
      throw new AppError("engineFacts.lastMoveLegal debe ser verdadero o falso.", 400);
    }
    facts.lastMoveLegal = value.lastMoveLegal;
  }

  if (value.candidateMove !== undefined && value.candidateMove !== null) {
    if (!isRecord(value.candidateMove)) {
      throw new AppError("engineFacts.candidateMove debe ser un objeto.", 400);
    }
    if (typeof value.candidateMove.legal !== "boolean") {
      throw new AppError("engineFacts.candidateMove.legal debe ser verdadero o falso.", 400);
    }
    facts.candidateMove = {
      from: parseSquare(value.candidateMove.from, "engineFacts.candidateMove.from"),
      to: parseSquare(value.candidateMove.to, "engineFacts.candidateMove.to"),
      legal: value.candidateMove.legal,
    };
  }

  if (value.stockfish !== undefined && value.stockfish !== null) {
    if (!isRecord(value.stockfish)) {
      throw new AppError("engineFacts.stockfish debe ser un objeto.", 400);
    }
    const stockfish: EngineFacts["stockfish"] = {};
    if (value.stockfish.bestMove !== undefined && value.stockfish.bestMove !== null) {
      if (!isRecord(value.stockfish.bestMove)) {
        throw new AppError("engineFacts.stockfish.bestMove debe ser un objeto.", 400);
      }
      stockfish.bestMove = {
        from: parseSquare(
          value.stockfish.bestMove.from,
          "engineFacts.stockfish.bestMove.from",
        ),
        to: parseSquare(value.stockfish.bestMove.to, "engineFacts.stockfish.bestMove.to"),
      };
    }
    if (value.stockfish.evaluation !== undefined) {
      if (typeof value.stockfish.evaluation !== "number" || !Number.isFinite(value.stockfish.evaluation)) {
        throw new AppError("engineFacts.stockfish.evaluation debe ser un número.", 400);
      }
      stockfish.evaluation = value.stockfish.evaluation;
    }
    if (value.stockfish.depth !== undefined) {
      if (typeof value.stockfish.depth !== "number" || !Number.isInteger(value.stockfish.depth)) {
        throw new AppError("engineFacts.stockfish.depth debe ser un entero.", 400);
      }
      stockfish.depth = value.stockfish.depth;
    }
    facts.stockfish = stockfish;
  }

  return facts;
}

export function parseChessTutorRequest(body: unknown): ChessTutorContext {
  if (!isRecord(body)) {
    throw new AppError("El cuerpo de la solicitud no es válido.", 400);
  }

  if (typeof body.question !== "string") {
    throw new AppError("La pregunta es obligatoria.", 400);
  }

  const question = body.question.trim();
  if (question.length === 0) {
    throw new AppError("La pregunta no puede estar vacía.", 400);
  }
  if (question.length > MAX_QUESTION_LENGTH) {
    throw new AppError("La pregunta es demasiado larga.", 400);
  }

  const fen = readOptionalString(body.fen, "fen");
  if (fen) {
    if (fen.length > MAX_FEN_LENGTH || !isPlausibleFen(fen)) {
      throw new AppError("El FEN no es válido.", 400);
    }
  } else if (questionNeedsPosition(question)) {
    throw new AppError(
      "Esta pregunta necesita el contexto de la partida (posición FEN).",
      400,
    );
  }

  const userColorRaw = readOptionalString(body.userColor, "userColor");
  if (userColorRaw && !USER_COLORS.has(userColorRaw as ChessTutorUserColor)) {
    throw new AppError("userColor debe ser white o black.", 400);
  }

  const difficultyRaw = readOptionalString(body.difficulty, "difficulty");
  if (difficultyRaw && !DIFFICULTIES.has(difficultyRaw as ChessTutorDifficulty)) {
    throw new AppError("difficulty no es válida.", 400);
  }

  const gameStatusRaw = readOptionalString(body.gameStatus, "gameStatus");
  if (gameStatusRaw && !STATUSES.has(gameStatusRaw as ChessTutorGameStatus)) {
    throw new AppError("gameStatus no es válido.", 400);
  }

  return {
    question,
    fen,
    userColor: userColorRaw as ChessTutorUserColor | undefined,
    difficulty: difficultyRaw as ChessTutorDifficulty | undefined,
    lastMove: parseLastMove(body.lastMove),
    history: parseHistory(body.history),
    gameStatus: gameStatusRaw as ChessTutorGameStatus | undefined,
    engineFacts: parseEngineFacts(body.engineFacts),
  };
}
