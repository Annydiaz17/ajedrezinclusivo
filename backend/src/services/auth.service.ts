import { AppError } from "../middleware/errorHandler.js";
import type { UserRepository } from "../repositories/userRepository.js";
import { toPublicUser } from "../repositories/userRepository.js";
import { hashPassword, verifyPassword } from "./password.service.js";
import type { JwtService } from "./jwt.service.js";
import {
  DEFAULT_ACCESSIBILITY_SETTINGS,
  type AccessibilitySettingsRecord,
} from "../types/auth.js";

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const MIN_PASSWORD = 8;
const MIN_NAME = 2;
const MAX_NAME = 80;

export function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}

export function parseRegisterBody(body: unknown) {
  if (typeof body !== "object" || body === null) {
    throw new AppError("El cuerpo de la solicitud no es válido.", 400);
  }
  const data = body as Record<string, unknown>;
  const emailRaw = typeof data.email === "string" ? data.email : "";
  const password = typeof data.password === "string" ? data.password : "";
  const displayName =
    typeof data.displayName === "string" ? data.displayName.trim() : "";

  const email = normalizeEmail(emailRaw);
  if (!EMAIL_RE.test(email)) {
    throw new AppError("El correo electrónico no es válido.", 400);
  }
  if (password.length < MIN_PASSWORD) {
    throw new AppError("La contraseña debe tener al menos 8 caracteres.", 400);
  }
  if (displayName.length < MIN_NAME || displayName.length > MAX_NAME) {
    throw new AppError("El nombre debe tener entre 2 y 80 caracteres.", 400);
  }
  return { email, password, displayName };
}

export function parseLoginBody(body: unknown) {
  if (typeof body !== "object" || body === null) {
    throw new AppError("El cuerpo de la solicitud no es válido.", 400);
  }
  const data = body as Record<string, unknown>;
  const email = normalizeEmail(typeof data.email === "string" ? data.email : "");
  const password = typeof data.password === "string" ? data.password : "";
  if (!EMAIL_RE.test(email) || password.length === 0) {
    throw new AppError("Correo o contraseña incorrectos.", 401);
  }
  return { email, password };
}

const TEXT_SCALES = ["small", "normal", "large", "veryLarge"] as const;
const VOICE_SPEEDS = ["slow", "normal", "fast"] as const;
const VOICE_PITCHES = ["low", "normal", "high"] as const;

function nearestTextScale(value: unknown): AccessibilitySettingsRecord["textScale"] {
  if (typeof value === "string" && (TEXT_SCALES as readonly string[]).includes(value)) {
    return value as AccessibilitySettingsRecord["textScale"];
  }
  const num = Number(value);
  if (!Number.isFinite(num)) {
    throw new AppError("textScale no es válido.", 400);
  }
  if (num < 0.8 || num > 1.6) {
    throw new AppError("textScale está fuera de rango.", 400);
  }
  const options: Array<{ name: AccessibilitySettingsRecord["textScale"]; factor: number }> = [
    { name: "small", factor: 0.9 },
    { name: "normal", factor: 1 },
    { name: "large", factor: 1.2 },
    { name: "veryLarge", factor: 1.45 },
  ];
  return options.reduce((best, option) =>
    Math.abs(option.factor - num) < Math.abs(best.factor - num) ? option : best,
  ).name;
}

function nearestVoiceSpeed(value: unknown): AccessibilitySettingsRecord["voiceSpeed"] {
  if (typeof value === "string" && (VOICE_SPEEDS as readonly string[]).includes(value)) {
    return value as AccessibilitySettingsRecord["voiceSpeed"];
  }
  const num = Number(value);
  if (!Number.isFinite(num) || num < 0 || num > 1) {
    throw new AppError("voiceSpeed está fuera de rango.", 400);
  }
  if (num < 0.4) return "slow";
  if (num > 0.62) return "fast";
  return "normal";
}

function nearestVoicePitch(value: unknown): AccessibilitySettingsRecord["voicePitch"] {
  if (typeof value === "string" && (VOICE_PITCHES as readonly string[]).includes(value)) {
    return value as AccessibilitySettingsRecord["voicePitch"];
  }
  const num = Number(value);
  if (!Number.isFinite(num) || num < 0.5 || num > 2) {
    throw new AppError("voicePitch está fuera de rango.", 400);
  }
  if (num < 0.85) return "low";
  if (num > 1.15) return "high";
  return "normal";
}

function parseVolume(value: unknown): number {
  const num = Number(value);
  if (!Number.isFinite(num)) {
    throw new AppError("voiceVolume no es válido.", 400);
  }
  const volume = num <= 1 ? Math.round(num * 100) : Math.round(num);
  if (volume < 0 || volume > 100) {
    throw new AppError("voiceVolume está fuera de rango.", 400);
  }
  return volume;
}

export function parseSettingsBody(body: unknown): AccessibilitySettingsRecord {
  if (typeof body !== "object" || body === null) {
    throw new AppError("El cuerpo de la solicitud no es válido.", 400);
  }
  const data = body as Record<string, unknown>;
  if (typeof data.highContrast !== "boolean") {
    throw new AppError("highContrast debe ser verdadero o falso.", 400);
  }
  if (typeof data.voiceEnabled !== "boolean") {
    throw new AppError("voiceEnabled debe ser verdadero o falso.", 400);
  }
  if (typeof data.confirmMoves !== "boolean") {
    throw new AppError("confirmMoves debe ser verdadero o falso.", 400);
  }
  return {
    textScale: nearestTextScale(data.textScale),
    highContrast: data.highContrast,
    voiceEnabled: data.voiceEnabled,
    voiceSpeed: nearestVoiceSpeed(data.voiceSpeed),
    confirmMoves: data.confirmMoves,
    voiceVolume: parseVolume(data.voiceVolume),
    voicePitch: nearestVoicePitch(data.voicePitch),
  };
}

export function settingsToApi(settings: AccessibilitySettingsRecord) {
  const textScale = {
    small: 0.9,
    normal: 1,
    large: 1.2,
    veryLarge: 1.45,
  }[settings.textScale];
  const voiceSpeed = {
    slow: 0.3,
    normal: 0.5,
    fast: 0.75,
  }[settings.voiceSpeed];
  const voicePitch = {
    low: 0.7,
    normal: 1,
    high: 1.3,
  }[settings.voicePitch];
  return {
    textScale,
    highContrast: settings.highContrast,
    voiceEnabled: settings.voiceEnabled,
    voiceSpeed,
    confirmMoves: settings.confirmMoves,
    voiceVolume: settings.voiceVolume,
    voicePitch,
  };
}

export class AuthService {
  constructor(
    private readonly users: UserRepository,
    private readonly jwt: JwtService,
  ) {}

  async register(body: unknown) {
    this.jwt.assertConfigured();
    const input = parseRegisterBody(body);
    const passwordHash = await hashPassword(input.password);
    const user = await this.users.createUser({
      email: input.email,
      passwordHash,
      displayName: input.displayName,
    });
    const accessToken = await this.jwt.sign(user.id);
    return { accessToken, user: toPublicUser(user) };
  }

  async login(body: unknown) {
    this.jwt.assertConfigured();
    const input = parseLoginBody(body);
    const user = await this.users.findByEmail(input.email);
    if (!user) {
      throw new AppError("Correo o contraseña incorrectos.", 401);
    }
    const ok = await verifyPassword(user.passwordHash, input.password);
    if (!ok) {
      throw new AppError("Correo o contraseña incorrectos.", 401);
    }
    const accessToken = await this.jwt.sign(user.id);
    return { accessToken, user: toPublicUser(user) };
  }

  async me(userId: string) {
    const user = await this.users.findById(userId);
    if (!user) {
      throw new AppError("Token inválido.", 401);
    }
    return toPublicUser(user);
  }

  async getSettings(userId: string) {
    const settings =
      (await this.users.getSettings(userId)) ?? DEFAULT_ACCESSIBILITY_SETTINGS;
    return settingsToApi(settings);
  }

  async updateSettings(userId: string, body: unknown) {
    const settings = parseSettingsBody(body);
    const saved = await this.users.upsertSettings(userId, settings);
    return settingsToApi(saved);
  }
}
