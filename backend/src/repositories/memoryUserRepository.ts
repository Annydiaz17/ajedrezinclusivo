import { randomUUID } from "node:crypto";
import { AppError } from "../middleware/errorHandler.js";
import type {
  AccessibilitySettingsRecord,
  CreateUserInput,
  UserRecord,
} from "../types/auth.js";
import { DEFAULT_ACCESSIBILITY_SETTINGS } from "../types/auth.js";
import type { UserRepository } from "./userRepository.js";

export class MemoryUserRepository implements UserRepository {
  private readonly users = new Map<string, UserRecord>();
  private readonly settings = new Map<string, AccessibilitySettingsRecord>();

  async createUser(input: CreateUserInput): Promise<UserRecord> {
    if ([...this.users.values()].some((user) => user.email === input.email)) {
      throw new AppError("Ya existe una cuenta con ese correo.", 409);
    }
    const now = new Date().toISOString();
    const user: UserRecord = {
      id: randomUUID(),
      email: input.email,
      passwordHash: input.passwordHash,
      displayName: input.displayName,
      createdAt: now,
      updatedAt: now,
    };
    this.users.set(user.id, user);
    this.settings.set(user.id, { ...DEFAULT_ACCESSIBILITY_SETTINGS });
    return user;
  }

  async findByEmail(email: string): Promise<UserRecord | null> {
    return [...this.users.values()].find((user) => user.email === email) ?? null;
  }

  async findById(id: string): Promise<UserRecord | null> {
    return this.users.get(id) ?? null;
  }

  async getSettings(userId: string): Promise<AccessibilitySettingsRecord | null> {
    if (!this.users.has(userId)) {
      return null;
    }
    return this.settings.get(userId) ?? { ...DEFAULT_ACCESSIBILITY_SETTINGS };
  }

  async upsertSettings(
    userId: string,
    settings: AccessibilitySettingsRecord,
  ): Promise<AccessibilitySettingsRecord> {
    if (!this.users.has(userId)) {
      throw new AppError("Usuario no encontrado.", 404);
    }
    this.settings.set(userId, { ...settings });
    return settings;
  }
}
