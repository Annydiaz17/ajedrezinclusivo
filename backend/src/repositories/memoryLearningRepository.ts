import { randomUUID } from "node:crypto";
import { AppError } from "../middleware/errorHandler.js";
import {
  LEARNING_CATALOG,
  UNPUBLISHED_DEMO_LESSON,
  type CatalogLesson,
} from "../data/learningCatalog.js";
import type {
  ExerciseAttemptRecord,
  LessonRecord,
  LessonStepRecord,
  LessonWithSteps,
  ProgressRecord,
  RecordAttemptInput,
  UpdateProgressInput,
} from "../types/learning.js";
import { comparePublishedLessons } from "../types/learning.js";
import type { LearningRepository } from "./learningRepository.js";

function nowIso(): string {
  return new Date().toISOString();
}

function cloneLesson(lesson: LessonRecord): LessonRecord {
  return { ...lesson };
}

function cloneStep(step: LessonStepRecord): LessonStepRecord {
  return { ...step };
}

function cloneProgress(progress: ProgressRecord): ProgressRecord {
  return { ...progress };
}

function cloneAttempt(attempt: ExerciseAttemptRecord): ExerciseAttemptRecord {
  return { ...attempt };
}

function materialize(catalog: CatalogLesson): LessonWithSteps {
  const now = nowIso();
  const id = randomUUID();
  const steps = catalog.steps.map((step) => ({
    id: randomUUID(),
    lessonId: id,
    order: step.order,
    type: step.type,
    title: step.title,
    instruction: step.instruction,
    content: step.content,
    positionFen: step.positionFen ?? null,
    expectedFrom: step.expectedFrom ?? null,
    expectedTo: step.expectedTo ?? null,
    explanation: step.explanation ?? null,
    createdAt: now,
    updatedAt: now,
  }));
  return {
    id,
    slug: catalog.slug,
    title: catalog.title,
    description: catalog.description,
    level: catalog.level,
    order: catalog.order,
    estimatedMinutes: catalog.estimatedMinutes,
    isPublished: catalog.isPublished,
    createdAt: now,
    updatedAt: now,
    steps,
  };
}

export class MemoryLearningRepository implements LearningRepository {
  private readonly lessons = new Map<string, LessonRecord>();
  private readonly steps = new Map<string, LessonStepRecord[]>();
  private readonly progress = new Map<string, ProgressRecord>();
  private readonly attempts = new Map<string, ExerciseAttemptRecord[]>();

  constructor(catalog: CatalogLesson[] = [...LEARNING_CATALOG, UNPUBLISHED_DEMO_LESSON]) {
    for (const item of catalog) {
      const lesson = materialize(item);
      this.lessons.set(lesson.id, {
        id: lesson.id,
        slug: lesson.slug,
        title: lesson.title,
        description: lesson.description,
        level: lesson.level,
        order: lesson.order,
        estimatedMinutes: lesson.estimatedMinutes,
        isPublished: lesson.isPublished,
        createdAt: lesson.createdAt,
        updatedAt: lesson.updatedAt,
      });
      this.steps.set(lesson.id, lesson.steps);
    }
  }

  private progressKey(userId: string, lessonId: string): string {
    return `${userId}:${lessonId}`;
  }

  async listPublishedLessons(): Promise<LessonRecord[]> {
    return [...this.lessons.values()]
      .filter((lesson) => lesson.isPublished)
      .sort(comparePublishedLessons)
      .map(cloneLesson);
  }

  async getPublishedLesson(lessonId: string): Promise<LessonWithSteps | null> {
    const lesson = this.lessons.get(lessonId);
    if (!lesson || !lesson.isPublished) return null;
    return {
      ...cloneLesson(lesson),
      steps: [...(this.steps.get(lessonId) ?? [])].sort((a, b) => a.order - b.order).map(cloneStep),
    };
  }

  async getLesson(lessonId: string): Promise<LessonWithSteps | null> {
    const lesson = this.lessons.get(lessonId);
    if (!lesson) return null;
    return {
      ...cloneLesson(lesson),
      steps: [...(this.steps.get(lessonId) ?? [])].sort((a, b) => a.order - b.order).map(cloneStep),
    };
  }

  async getStep(stepId: string): Promise<LessonStepRecord | null> {
    for (const list of this.steps.values()) {
      const found = list.find((step) => step.id === stepId);
      if (found) return cloneStep(found);
    }
    return null;
  }

  async countSteps(lessonId: string): Promise<number> {
    return this.steps.get(lessonId)?.length ?? 0;
  }

  async maxStepOrder(lessonId: string): Promise<number> {
    const list = this.steps.get(lessonId) ?? [];
    return list.reduce((max, step) => Math.max(max, step.order), 0);
  }

  async getProgress(userId: string, lessonId: string): Promise<ProgressRecord | null> {
    const found = this.progress.get(this.progressKey(userId, lessonId));
    return found ? cloneProgress(found) : null;
  }

  async listProgress(userId: string): Promise<ProgressRecord[]> {
    return [...this.progress.values()]
      .filter((item) => item.userId === userId)
      .sort((a, b) => (a.updatedAt < b.updatedAt ? 1 : -1))
      .map(cloneProgress);
  }

  async startProgress(userId: string, lessonId: string): Promise<ProgressRecord> {
    const existing = this.progress.get(this.progressKey(userId, lessonId));
    if (existing) return cloneProgress(existing);
    const now = nowIso();
    const firstStep = (this.steps.get(lessonId) ?? []).slice().sort((a, b) => a.order - b.order)[0];
    const created: ProgressRecord = {
      id: randomUUID(),
      userId,
      lessonId,
      status: "IN_PROGRESS",
      currentStep: firstStep?.order ?? 0,
      completedSteps: 0,
      correctExercises: 0,
      incorrectExercises: 0,
      startedAt: now,
      completedAt: null,
      updatedAt: now,
    };
    this.progress.set(this.progressKey(userId, lessonId), created);
    this.attempts.set(created.id, []);
    return cloneProgress(created);
  }

  async updateProgress(
    userId: string,
    lessonId: string,
    input: UpdateProgressInput,
  ): Promise<ProgressRecord> {
    const existing = this.progress.get(this.progressKey(userId, lessonId));
    if (!existing) {
      throw new AppError("No hay progreso para esta lección.", 404);
    }
    const now = nowIso();
    const next: ProgressRecord = {
      ...existing,
      currentStep: input.currentStep,
      completedSteps: input.completedSteps,
      updatedAt: now,
    };
    this.progress.set(this.progressKey(userId, lessonId), next);
    return cloneProgress(next);
  }

  async completeProgress(
    userId: string,
    lessonId: string,
    completedSteps: number,
  ): Promise<ProgressRecord> {
    const existing = await this.startProgress(userId, lessonId);
    const now = nowIso();
    const next: ProgressRecord = {
      ...existing,
      status: "COMPLETED",
      completedSteps,
      currentStep: Math.max(existing.currentStep, completedSteps),
      completedAt: existing.completedAt ?? now,
      updatedAt: now,
    };
    this.progress.set(this.progressKey(userId, lessonId), next);
    return cloneProgress(next);
  }

  async recordAttempt(
    userId: string,
    lessonId: string,
    stepId: string,
    input: RecordAttemptInput,
  ): Promise<{ attempt: ExerciseAttemptRecord; progress: ProgressRecord }> {
    const existing = this.progress.get(this.progressKey(userId, lessonId));
    if (!existing) {
      throw new AppError("Inicia la lección antes de registrar ejercicios.", 409);
    }
    const attempt: ExerciseAttemptRecord = {
      id: randomUUID(),
      progressId: existing.id,
      stepId,
      isCorrect: input.isCorrect,
      attemptedFrom: input.attemptedFrom,
      attemptedTo: input.attemptedTo,
      createdAt: nowIso(),
    };
    const list = this.attempts.get(existing.id) ?? [];
    list.push(attempt);
    this.attempts.set(existing.id, list);
    const now = nowIso();
    const next: ProgressRecord = {
      ...existing,
      correctExercises: existing.correctExercises + (input.isCorrect ? 1 : 0),
      incorrectExercises: existing.incorrectExercises + (input.isCorrect ? 0 : 1),
      updatedAt: now,
    };
    this.progress.set(this.progressKey(userId, lessonId), next);
    return { attempt: cloneAttempt(attempt), progress: cloneProgress(next) };
  }
}
