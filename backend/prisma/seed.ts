import { PrismaClient } from "@prisma/client";
import argon2 from "argon2";
import { LEARNING_CATALOG } from "../src/data/learningCatalog.js";

const prisma = new PrismaClient();

async function seedDemoUser() {
  const email = "demo@ajedrez-inclusivo.local";
  const existing = await prisma.user.findUnique({ where: { email } });
  if (existing) {
    return;
  }

  await prisma.user.create({
    data: {
      email,
      displayName: "Usuario Demo",
      passwordHash: await argon2.hash("DemoPass123", { type: argon2.argon2id }),
      accessibilitySettings: {
        create: {},
      },
    },
  });
}

async function seedLessons() {
  for (const lesson of LEARNING_CATALOG) {
    const existing = await prisma.lesson.findUnique({
      where: { slug: lesson.slug },
      include: { steps: true },
    });
    if (existing) {
      continue;
    }
    await prisma.lesson.create({
      data: {
        slug: lesson.slug,
        title: lesson.title,
        description: lesson.description,
        level: lesson.level,
        order: lesson.order,
        estimatedMinutes: lesson.estimatedMinutes,
        isPublished: lesson.isPublished,
        steps: {
          create: lesson.steps.map((step) => ({
            order: step.order,
            type: step.type,
            title: step.title,
            instruction: step.instruction,
            content: step.content,
            positionFen: step.positionFen ?? null,
            expectedFrom: step.expectedFrom ?? null,
            expectedTo: step.expectedTo ?? null,
            explanation: step.explanation ?? null,
          })),
        },
      },
    });
  }
}

async function main() {
  await seedDemoUser();
  await seedLessons();
}

main()
  .catch((error: unknown) => {
    console.error("Seed falló.");
    console.error(error instanceof Error ? error.name : "Error");
    process.exitCode = 1;
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
