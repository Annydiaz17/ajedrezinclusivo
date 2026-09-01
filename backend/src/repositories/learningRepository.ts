import type {
  ExerciseAttemptRecord,
  LessonRecord,
  LessonStepRecord,
  LessonWithSteps,
  ProgressRecord,
  RecordAttemptInput,
  UpdateProgressInput,
} from "../types/learning.js";

export type LearningRepository = {
  listPublishedLessons(): Promise<LessonRecord[]>;
  getPublishedLesson(lessonId: string): Promise<LessonWithSteps | null>;
  getLesson(lessonId: string): Promise<LessonWithSteps | null>;
  getStep(stepId: string): Promise<LessonStepRecord | null>;
  countSteps(lessonId: string): Promise<number>;
  maxStepOrder(lessonId: string): Promise<number>;
  getProgress(userId: string, lessonId: string): Promise<ProgressRecord | null>;
  listProgress(userId: string): Promise<ProgressRecord[]>;
  startProgress(userId: string, lessonId: string): Promise<ProgressRecord>;
  updateProgress(
    userId: string,
    lessonId: string,
    input: UpdateProgressInput,
  ): Promise<ProgressRecord>;
  completeProgress(userId: string, lessonId: string, completedSteps: number): Promise<ProgressRecord>;
  recordAttempt(
    userId: string,
    lessonId: string,
    stepId: string,
    input: RecordAttemptInput,
  ): Promise<{ attempt: ExerciseAttemptRecord; progress: ProgressRecord }>;
};
