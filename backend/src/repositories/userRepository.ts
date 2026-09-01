import type {
  AccessibilitySettingsRecord,
  CreateUserInput,
  UserRecord,
} from "../types/auth.js";

export type UserRepository = {
  createUser(input: CreateUserInput): Promise<UserRecord>;
  findByEmail(email: string): Promise<UserRecord | null>;
  findById(id: string): Promise<UserRecord | null>;
  getSettings(userId: string): Promise<AccessibilitySettingsRecord | null>;
  upsertSettings(
    userId: string,
    settings: AccessibilitySettingsRecord,
  ): Promise<AccessibilitySettingsRecord>;
};

export function toPublicUser(user: UserRecord) {
  return {
    id: user.id,
    email: user.email,
    displayName: user.displayName,
  };
}
