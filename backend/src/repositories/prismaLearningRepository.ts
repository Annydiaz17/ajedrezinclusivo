import { AppError } from "../middleware/errorHandler.js";
import { getPrisma } from "../services/prisma.service.js";
import type {
  ExerciseAttemptRecord,
  LearningLevel,
  LessonProgressStatus,
  LessonRecord,
  LessonStepRecord,
  LessonStepType,
  LessonWithSteps,
  ProgressRecord,
  RecordAttemptInput,
  UpdateProgressInput,
} from "../types/learning.js";
import type { LearningRepository } from "./learningRepository.js";

function isPrismaCode(error: unknown, code: string): boolean {
  return (
    typeof error === "object" &&
    error !== null &&
    "code" in error &&
    error.code === code
  );
}

function rethrowPrisma(error: unknown): never {
  if (error instanceof AppError) {
    throw error;
  }
  if (isPrismaCode(error, "P2002")) {
    throw new AppError("Ya existe un progreso para esta lección.", 409);
  }
  if (isPrismaCode(error, "P2028")) {
    throw new AppError("No se pudo guardar el progreso. Inténtalo de nuevo.", 503);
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

function asLesson(row: {
  id: string;
  slug: string;
  title: string;
  description: string;
  level: LearningLevel;
  order: number;
  estimatedMinutes: number;
  isPublished: boolean;
  createdAt: Date;
  updatedAt: Date;
}): LessonRecord {
  return {
    id: row.id,
    slug: row.slug,
    title: row.title,
    description: row.description,
    level: row.level,
    order: row.order,
    estimatedMinutes: row.estimatedMinutes,
    isPublished: row.isPublished,
    createdAt: row.createdAt.toISOString(),
    updatedAt: row.updatedAt.toISOString(),
  };
}

function asStep(row: {
  id: string;
  lessonId: string;
  order: number;
  type: LessonStepType;
  title: string;
  instruction: string;
  content: string;
  positionFen: string | null;
  expectedFrom: string | null;
  expectedTo: string | null;
  explanation: string | null;
  createdAt: Date;
  updatedAt: Date;
}): LessonStepRecord {
  return {
    id: row.id,
    lessonId: row.lessonId,
    order: row.order,
    type: row.type,
    title: row.title,
    instruction: row.instruction,
    content: row.content,
    positionFen: row.positionFen,
    expectedFrom: row.expectedFrom,
    expectedTo: row.expectedTo,
    explanation: row.explanation,
    createdAt: row.createdAt.toISOString(),
    updatedAt: row.updatedAt.toISOString(),
  };
}

function asProgress(row: {
  id: string;
  userId: string;
  lessonId: string;
  status: LessonProgressStatus;
  currentStep: number;
  completedSteps: number;
  correctExercises: number;
  incorrectExercises: number;
  startedAt: Date;
  completedAt: Date | null;
  updatedAt: Date;
}): ProgressRecord {
  return {
    id: row.id,
    userId: row.userId,
    lessonId: row.lessonId,
    status: row.status,
    currentStep: row.currentStep,
    completedSteps: row.completedSteps,
    correctExercises: row.correctExercises,
    incorrectExercises: row.incorrectExercises,
    startedAt: row.startedAt.toISOString(),
    completedAt: row.completedAt?.toISOString() ?? null,
    updatedAt: row.updatedAt.toISOString(),
  };
}

function asAttempt(row: {
  id: string;
  progressId: string;
  stepId: string;
  isCorrect: boolean;
  attemptedFrom: string;
  attemptedTo: string;
  createdAt: Date;
}): ExerciseAttemptRecord {
  return {
    id: row.id,
    progressId: row.progressId,
    stepId: row.stepId,
    isCorrect: row.isCorrect,
    attemptedFrom: row.attemptedFrom,
    attemptedTo: row.attemptedTo,
    createdAt: row.createdAt.toISOString(),
  };
}

export class PrismaLearningRepository implements LearningRepository {
  async listPublishedLessons(): Promise<LessonRecord[]> {
    try {
      const rows = await getPrisma().lesson.findMany({
        where: { isPublished: true },
        orderBy: [{ level: "asc" }, { order: "asc" }],
      });
      return rows.map(asLesson);
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async getPublishedLesson(lessonId: string): Promise<LessonWithSteps | null> {
    try {
      const row = await getPrisma().lesson.findFirst({
        where: { id: lessonId, isPublished: true },
        include: { steps: { orderBy: { order: "asc" } } },
      });
      if (!row) return null;
      return { ...asLesson(row), steps: row.steps.map(asStep) };
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async getLesson(lessonId: string): Promise<LessonWithSteps | null> {
    try {
      const row = await getPrisma().lesson.findUnique({
        where: { id: lessonId },
        include: { steps: { orderBy: { order: "asc" } } },
      });
      if (!row) return null;
      return { ...asLesson(row), steps: row.steps.map(asStep) };
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async getStep(stepId: string): Promise<LessonStepRecord | null> {
    try {
      const row = await getPrisma().lessonStep.findUnique({ where: { id: stepId } });
      return row ? asStep(row) : null;
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async countSteps(lessonId: string): Promise<number> {
    try {
      return await getPrisma().lessonStep.count({ where: { lessonId } });
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async maxStepOrder(lessonId: string): Promise<number> {
    try {
      const row = await getPrisma().lessonStep.aggregate({
        where: { lessonId },
        _max: { order: true },
      });
      return row._max.order ?? 0;
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async getProgress(userId: string, lessonId: string): Promise<ProgressRecord | null> {
    try {
      const row = await getPrisma().userLessonProgress.findUnique({
        where: { userId_lessonId: { userId, lessonId } },
      });
      return row ? asProgress(row) : null;
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async listProgress(userId: string): Promise<ProgressRecord[]> {
    try {
      const rows = await getPrisma().userLessonProgress.findMany({
        where: { userId },
        orderBy: { updatedAt: "desc" },
      });
      return rows.map(asProgress);
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async startProgress(userId: string, lessonId: string): Promise<ProgressRecord> {
    const prisma = getPrisma();
    try {
      const existing = await prisma.userLessonProgress.findUnique({
        where: { userId_lessonId: { userId, lessonId } },
      });
      if (existing) return asProgress(existing);

      const first = await prisma.lessonStep.findFirst({
        where: { lessonId },
        orderBy: { order: "asc" },
      });
      const created = await prisma.userLessonProgress.create({
        data: {
          userId,
          lessonId,
          status: "IN_PROGRESS",
          currentStep: first?.order ?? 0,
        },
      });
      return asProgress(created);
    } catch (error) {
      if (isPrismaCode(error, "P2002")) {
        const again = await prisma.userLessonProgress.findUnique({
          where: { userId_lessonId: { userId, lessonId } },
        });
        if (again) return asProgress(again);
      }
      rethrowPrisma(error);
    }
  }

  async updateProgress(
    userId: string,
    lessonId: string,
    input: UpdateProgressInput,
  ): Promise<ProgressRecord> {
    try {
      const existing = await this.getProgress(userId, lessonId);
      if (!existing) {
        throw new AppError("No hay progreso para esta lección.", 404);
      }
      const row = await getPrisma().userLessonProgress.update({
        where: { id: existing.id },
        data: {
          currentStep: input.currentStep,
          completedSteps: input.completedSteps,
        },
      });
      return asProgress(row);
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async completeProgress(
    userId: string,
    lessonId: string,
    completedSteps: number,
  ): Promise<ProgressRecord> {
    try {
      const existing = await this.startProgress(userId, lessonId);
      const row = await getPrisma().userLessonProgress.update({
        where: { id: existing.id },
        data: {
          status: "COMPLETED",
          completedSteps,
          currentStep: Math.max(existing.currentStep, completedSteps),
          completedAt: existing.completedAt ? new Date(existing.completedAt) : new Date(),
        },
      });
      return asProgress(row);
    } catch (error) {
      rethrowPrisma(error);
    }
  }

  async recordAttempt(
    userId: string,
    lessonId: string,
    stepId: string,
    input: RecordAttemptInput,
  ): Promise<{ attempt: ExerciseAttemptRecord; progress: ProgressRecord }> {
    const prisma = getPrisma();
    try {
      const existing = await this.getProgress(userId, lessonId);
      if (!existing) {
        throw new AppError("Inicia la lección antes de registrar ejercicios.", 409);
      }
      const [attemptRow] = await prisma.$transaction([
        prisma.exerciseAttempt.create({
          data: {
            progressId: existing.id,
            stepId,
            isCorrect: input.isCorrect,
            attemptedFrom: input.attemptedFrom,
            attemptedTo: input.attemptedTo,
          },
        }),
        prisma.userLessonProgress.update({
          where: { id: existing.id },
          data: input.isCorrect
            ? { correctExercises: { increment: 1 } }
            : { incorrectExercises: { increment: 1 } },
        }),
      ]);
      const progress = await prisma.userLessonProgress.findUniqueOrThrow({
        where: { id: existing.id },
      });
      return { attempt: asAttempt(attemptRow), progress: asProgress(progress) };
    } catch (error) {
      rethrowPrisma(error);
    }
  }
}
