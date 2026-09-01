import { AppError } from "../middleware/errorHandler.js";
import type { LearningRepository } from "../repositories/learningRepository.js";
import {
  notStartedProgress,
  toPublicProgress,
  type PublicAttempt,
  type PublicLesson,
  type PublicLessonWithSteps,
  type PublicProgress,
} from "../types/learning.js";
import {
  parseAttemptBody,
  parseLessonId,
  parseStepId,
  parseUpdateProgressBody,
} from "../utils/learningValidation.js";

export class LearningService {
  constructor(private readonly learning: LearningRepository) {}

  async listLessons(): Promise<{ lessons: PublicLesson[] }> {
    const lessons = await this.learning.listPublishedLessons();
    return { lessons };
  }

  async getLesson(lessonIdRaw: string): Promise<{ lesson: PublicLessonWithSteps }> {
    const lessonId = parseLessonId(lessonIdRaw);
    const lesson = await this.learning.getPublishedLesson(lessonId);
    if (!lesson) {
      throw new AppError("La lección no existe.", 404);
    }
    return { lesson };
  }

  async listProgress(userId: string): Promise<{ progress: PublicProgress[] }> {
    const progress = await this.learning.listProgress(userId);
    return { progress: progress.map(toPublicProgress) };
  }

  async getLessonProgress(
    userId: string,
    lessonIdRaw: string,
  ): Promise<{ progress: PublicProgress }> {
    const lessonId = parseLessonId(lessonIdRaw);
    const lesson = await this.learning.getPublishedLesson(lessonId);
    if (!lesson) {
      throw new AppError("La lección no existe.", 404);
    }
    const existing = await this.learning.getProgress(userId, lessonId);
    return {
      progress: existing ? toPublicProgress(existing) : notStartedProgress(lessonId),
    };
  }

  async startLesson(
    userId: string,
    lessonIdRaw: string,
  ): Promise<{ progress: PublicProgress }> {
    const lessonId = parseLessonId(lessonIdRaw);
    const lesson = await this.learning.getPublishedLesson(lessonId);
    if (!lesson) {
      throw new AppError("La lección no existe.", 404);
    }
    const progress = await this.learning.startProgress(userId, lessonId);
    return { progress: toPublicProgress(progress) };
  }

  async updateProgress(
    userId: string,
    lessonIdRaw: string,
    body: unknown,
  ): Promise<{ progress: PublicProgress }> {
    const lessonId = parseLessonId(lessonIdRaw);
    const lesson = await this.learning.getPublishedLesson(lessonId);
    if (!lesson) {
      throw new AppError("La lección no existe.", 404);
    }
    const input = parseUpdateProgressBody(body);
    const maxOrder = await this.learning.maxStepOrder(lessonId);
    const stepCount = await this.learning.countSteps(lessonId);
    if (input.currentStep > maxOrder) {
      throw new AppError("currentStep está fuera de rango.", 400);
    }
    if (input.completedSteps > stepCount) {
      throw new AppError("completedSteps está fuera de rango.", 400);
    }
    const progress = await this.learning.updateProgress(userId, lessonId, input);
    return { progress: toPublicProgress(progress) };
  }

  async completeLesson(
    userId: string,
    lessonIdRaw: string,
  ): Promise<{ progress: PublicProgress }> {
    const lessonId = parseLessonId(lessonIdRaw);
    const lesson = await this.learning.getPublishedLesson(lessonId);
    if (!lesson) {
      throw new AppError("La lección no existe.", 404);
    }
    const stepCount = await this.learning.countSteps(lessonId);
    const progress = await this.learning.completeProgress(userId, lessonId, stepCount);
    return { progress: toPublicProgress(progress) };
  }

  async recordAttempt(
    userId: string,
    lessonIdRaw: string,
    stepIdRaw: string,
    body: unknown,
  ): Promise<{ attempt: PublicAttempt; progress: PublicProgress }> {
    const lessonId = parseLessonId(lessonIdRaw);
    const stepId = parseStepId(stepIdRaw);
    const lesson = await this.learning.getPublishedLesson(lessonId);
    if (!lesson) {
      throw new AppError("La lección no existe.", 404);
    }
    const step = await this.learning.getStep(stepId);
    if (!step || step.lessonId !== lessonId) {
      throw new AppError("El paso no pertenece a esta lección.", 404);
    }
    const input = parseAttemptBody(body);
    const result = await this.learning.recordAttempt(userId, lessonId, stepId, input);
    const { progressId: _progressId, ...attempt } = result.attempt;
    void _progressId;
    return {
      attempt,
      progress: toPublicProgress(result.progress),
    };
  }
}
