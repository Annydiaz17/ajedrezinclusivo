/**
 * Tipos iniciales del dominio (preparados para fases posteriores).
 */

export interface User {
  id: string;
  displayName: string;
  createdAt: string;
}

export interface Game {
  id: string;
  status: "pending" | "active" | "finished";
  createdAt: string;
}

export interface Move {
  id: string;
  gameId: string;
  san: string;
  from: string;
  to: string;
  playedAt: string;
}

export interface AccessibilitySettings {
  speechRate?: number;
  speechPitch?: number;
  announceMoves: boolean;
  highContrast: boolean;
  largeText: boolean;
}
