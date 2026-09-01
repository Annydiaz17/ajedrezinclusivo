import { PrismaClient } from "@prisma/client";
import { env } from "../config/env.js";

let client: PrismaClient | null = null;

export function getPrisma(): PrismaClient {
  if (!env.databaseUrl.trim()) {
    throw new Error("DATABASE_URL no está configurada.");
  }
  if (!client) {
    client = new PrismaClient();
  }
  return client;
}

export async function disconnectPrisma(): Promise<void> {
  if (client) {
    await client.$disconnect();
    client = null;
  }
}
