import { AppError } from "../middleware/errorHandler.js";
import { getPrisma } from "../services/prisma.service.js";
import type {
  AccessibilitySettingsRecord,
  CreateUserInput,
  UserRecord,
} from "../types/auth.js";
import { DEFAULT_ACCESSIBILITY_SETTINGS } from "../types/auth.js";
import type { UserRepository } from "./userRepository.js";

function asSettings(value: {
  textScale: string;
  highContrast: boolean;
  voiceEnabled: boolean;
  voiceSpeed: string;
  confirmMoves: boolean;
  voiceVolume: number;
  voicePitch: string;
}): AccessibilitySettingsRecord {
  return {
    textScale: value.textScale as AccessibilitySettingsRecord["textScale"],
    highContrast: value.highContrast,
    voiceEnabled: value.voiceEnabled,
    voiceSpeed: value.voiceSpeed as AccessibilitySettingsRecord["voiceSpeed"],
    confirmMoves: value.confirmMoves,
    voiceVolume: value.voiceVolume,
    voicePitch: value.voicePitch as AccessibilitySettingsRecord["voicePitch"],
  };
}

function rethrowPrisma(error: unknown): never {
  if (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    error.code === "P2002"
  ) {
    throw new AppError("Ya existe una cuenta con ese correo.", 409);
  }
  const name = error instanceof Error ? error.name : "";
  const code =
    typeof error === "object" && error !== null && "code" in error
      ? String(error.code)
      : "";
  if (
    name === "PrismaClientInitializationError" ||
    code === "P1001" ||
    code === "P1017" ||
    code === "P2021"
  ) {
    throw new AppError("La base de datos no está disponible.", 503);
  }
  throw error;
}

export class PrismaUserRepository implements UserRepository {
  async createUser(input: CreateUserInput): Promise<UserRecord> {
    try {
      const user = await getPrisma().user.create({
        data: {
          email: input.email,
          passwordHash: input.passwordHash,
          displayName: input.displayName,
          accessibilitySettings: {
            create: { ...DEFAULT_ACCESSIBILITY_SETTINGS },
          },
        },
      });
      return {
        id: user.id,
        email: user.email,
        passwordHash: user.passwordHash,
        displayName: user.displayName,
        createdAt: user.createdAt.toISOString(),
        updatedAt: user.updatedAt.toISOString(),
      };
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async findByEmail(email: string): Promise<UserRecord | null> {
    try {
      const user = await getPrisma().user.findUnique({ where: { email } });
      if (!user) return null;
      return {
        id: user.id,
        email: user.email,
        passwordHash: user.passwordHash,
        displayName: user.displayName,
        createdAt: user.createdAt.toISOString(),
        updatedAt: user.updatedAt.toISOString(),
      };
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async findById(id: string): Promise<UserRecord | null> {
    try {
      const user = await getPrisma().user.findUnique({ where: { id } });
      if (!user) return null;
      return {
        id: user.id,
        email: user.email,
        passwordHash: user.passwordHash,
        displayName: user.displayName,
        createdAt: user.createdAt.toISOString(),
        updatedAt: user.updatedAt.toISOString(),
      };
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async getSettings(userId: string): Promise<AccessibilitySettingsRecord | null> {
    try {
      const row = await getPrisma().accessibilitySettings.findUnique({
        where: { userId },
      });
      if (!row) return { ...DEFAULT_ACCESSIBILITY_SETTINGS };
      return asSettings(row);
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async upsertSettings(
    userId: string,
    settings: AccessibilitySettingsRecord,
  ): Promise<AccessibilitySettingsRecord> {
    try {
      const row = await getPrisma().accessibilitySettings.upsert({
        where: { userId },
        update: { ...settings },
        create: { userId, ...settings },
      });
      return asSettings(row);
    } catch (error) {
      rethrowPrisma(error);
    }
  }
}
