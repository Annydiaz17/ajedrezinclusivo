export type PublicUser = {
  id: string;
  email: string;
  displayName: string;
};

export type UserRecord = PublicUser & {
  passwordHash: string;
  createdAt: string;
  updatedAt: string;
};

export type AccessibilitySettingsRecord = {
  textScale: "small" | "normal" | "large" | "veryLarge";
  highContrast: boolean;
  voiceEnabled: boolean;
  voiceSpeed: "slow" | "normal" | "fast";
  confirmMoves: boolean;
  voiceVolume: number;
  voicePitch: "low" | "normal" | "high";
};

export const DEFAULT_ACCESSIBILITY_SETTINGS: AccessibilitySettingsRecord = {
  textScale: "normal",
  highContrast: false,
  voiceEnabled: false,
  voiceSpeed: "normal",
  confirmMoves: true,
  voiceVolume: 80,
  voicePitch: "normal",
};

export type CreateUserInput = {
  email: string;
  passwordHash: string;
  displayName: string;
};
