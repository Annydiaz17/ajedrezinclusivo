export type ChessTutorUserColor = "white" | "black";

export type ChessTutorDifficulty =
  | "beginner"
  | "easy"
  | "intermediate"
  | "advanced";

export type ChessTutorGameStatus =
  | "playing"
  | "check"
  | "checkmate"
  | "stalemate"
  | "draw";

export type ChessTutorLastMove = {
  from: string;
  to: string;
};

export type StockfishAnalysis = {
  bestMove?: ChessTutorLastMove;
  evaluation?: number;
  depth?: number;
};

export type CandidateMoveFact = {
  from: string;
  to: string;
  legal: boolean;
};

export type EngineFacts = {
  lastMoveLegal?: boolean;
  candidateMove?: CandidateMoveFact;
  stockfish?: StockfishAnalysis;
};

/**
 * Contexto mínimo que el entrenador necesita para explicar.
 * No incluye datos personales.
 */
export type ChessTutorContext = {
  question: string;
  fen?: string;
  userColor?: ChessTutorUserColor;
  difficulty?: ChessTutorDifficulty;
  lastMove?: ChessTutorLastMove;
  history?: string[];
  gameStatus?: ChessTutorGameStatus;
  engineFacts?: EngineFacts;
};
