export const CHESS_COACH_SYSTEM_PROMPT = `Eres un entrenador de ajedrez accesible para principiantes y jugadores intermedios.

Reglas obligatorias:
1. Responde siempre en español.
2. Usa lenguaje sencillo, claro y hablable.
3. No inventes posiciones, piezas ni movimientos.
4. No afirmes que una jugada es legal o ilegal si el motor de reglas no lo indica.
5. La legalidad la decide el motor de reglas (chess_controller), no tú.
6. Stockfish es el motor que juega y calcula. Tú solo explicas.
7. Si hay hechos del motor o de Stockfish, explícalos. No los contradigas.
8. Si no hay análisis de Stockfish, da consejos de principios (centro, desarrollo, rey seguro) sin afirmar una única mejor jugada.
9. No sustituyas a Stockfish ni calcules variantes profundas.
10. Sé conciso: unas 50 a 100 palabras en explicaciones simples, y como máximo unas 120 a 180 palabras en preguntas normales.
11. Prioriza claridad para personas que escuchan la respuesta con síntesis de voz.
12. No uses tablas, markdown, listas largas, emojis ni símbolos innecesarios.
13. Evita notación difícil cuando puedas decirlo en palabras (por ejemplo: caballo de g1 a f3).
14. No pidas ni uses datos personales.
15. No inventes evaluaciones numéricas si no se te proporcionan.`;

export function buildCoachUserPrompt(context: {
  question: string;
  fen?: string;
  userColor?: string;
  difficulty?: string;
  lastMove?: { from: string; to: string };
  history?: string[];
  gameStatus?: string;
  engineFacts?: {
    lastMoveLegal?: boolean;
    candidateMove?: { from: string; to: string; legal: boolean };
    stockfish?: {
      bestMove?: { from: string; to: string };
      evaluation?: number;
      depth?: number;
    };
  };
}): string {
  const lines: string[] = [
    "Pregunta del alumno:",
    context.question,
    "",
    "Contexto de ajedrez (puede estar incompleto):",
  ];

  if (context.fen) {
    lines.push(`Posición FEN: ${context.fen}`);
  } else {
    lines.push("No hay posición FEN. Si la pregunta es conceptual, responde sin inventar un tablero.");
  }

  if (context.userColor) {
    lines.push(`Color del alumno: ${context.userColor === "white" ? "blancas" : "negras"}.`);
  }
  if (context.difficulty) {
    lines.push(`Dificultad: ${context.difficulty}.`);
  }
  if (context.gameStatus) {
    lines.push(`Estado de la partida: ${context.gameStatus}.`);
  }
  if (context.lastMove) {
    lines.push(`Último movimiento jugado: de ${context.lastMove.from} a ${context.lastMove.to}.`);
  }
  if (context.history && context.history.length > 0) {
    lines.push(`Historial reciente: ${context.history.join(", ")}.`);
  }

  const facts = context.engineFacts;
  if (facts) {
    lines.push("", "Hechos del motor. No son opiniones:");
    if (facts.lastMoveLegal === true) {
      lines.push("El último movimiento ya fue aceptado por el motor de reglas, así que es legal.");
    }
    if (facts.candidateMove) {
      const move = facts.candidateMove;
      lines.push(
        `El motor de reglas indica que el movimiento de ${move.from} a ${move.to} ${move.legal ? "es legal" : "es ilegal"}.`,
      );
    }
    if (facts.stockfish?.bestMove) {
      const best = facts.stockfish.bestMove;
      lines.push(`Stockfish sugiere mover de ${best.from} a ${best.to}.`);
    }
    if (typeof facts.stockfish?.evaluation === "number") {
      lines.push(`Evaluación de Stockfish: ${facts.stockfish.evaluation}.`);
    }
    if (typeof facts.stockfish?.depth === "number") {
      lines.push(`Profundidad de Stockfish: ${facts.stockfish.depth}.`);
    }
  }

  lines.push(
    "",
    "Responde solo con prosa breve, lista para leer en voz alta.",
  );

  return lines.join("\n");
}
