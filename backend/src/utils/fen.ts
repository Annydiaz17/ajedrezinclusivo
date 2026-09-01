const PIECE = /[prnbqkPRNBQK]/;

export function isPlausibleFen(fen: string): boolean {
  const parts = fen.trim().split(/\s+/);
  if (parts.length < 1 || parts.length > 6) {
    return false;
  }

  const ranks = parts[0].split("/");
  if (ranks.length !== 8) {
    return false;
  }

  for (const rank of ranks) {
    let files = 0;
    for (const char of rank) {
      if (/[1-8]/.test(char)) {
        files += Number(char);
      } else if (PIECE.test(char)) {
        files += 1;
      } else {
        return false;
      }
    }
    if (files !== 8) {
      return false;
    }
  }

  if (parts.length >= 2 && parts[1] !== "w" && parts[1] !== "b") {
    return false;
  }

  return true;
}

export function questionNeedsPosition(question: string): boolean {
  const normalized = question
    .toLowerCase()
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "");

  const patterns = [
    /esta jugada/,
    /mi jugada/,
    /esta posicion/,
    /esta partida/,
    /por que (fue|era|es) (mala|buena)/,
    /por que (mi|esta)/,
    /que deberia intentar/,
    /que estoy haciendo/,
    /explicame esta/,
    /que pieza deberia/,
    /jugada (mala|buena)/,
  ];

  return patterns.some((pattern) => pattern.test(normalized));
}
