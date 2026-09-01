export const LEARNING_LEVELS = [
  "BEGINNER",
  "ELEMENTARY",
  "INTERMEDIATE",
  "ADVANCED",
] as const;

export const LESSON_STEP_TYPES = [
  "TEXT",
  "EXPLANATION",
  "POSITION",
  "EXERCISE",
  "QUIZ",
] as const;

export const LESSON_PROGRESS_STATUSES = [
  "NOT_STARTED",
  "IN_PROGRESS",
  "COMPLETED",
] as const;

export type LearningLevel = (typeof LEARNING_LEVELS)[number];
export type LessonStepType = (typeof LESSON_STEP_TYPES)[number];
export type LessonProgressStatus = (typeof LESSON_PROGRESS_STATUSES)[number];

export const LEARNING_LEVEL_RANK: Record<LearningLevel, number> = {
  BEGINNER: 0,
  ELEMENTARY: 1,
  INTERMEDIATE: 2,
  ADVANCED: 3,
};

export type LessonRecord = {
  id: string;
  slug: string;
  title: string;
  description: string;
  level: LearningLevel;
  order: number;
  estimatedMinutes: number;
  isPublished: boolean;
  createdAt: string;
  updatedAt: string;
};

export type LessonStepRecord = {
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
  createdAt: string;
  updatedAt: string;
};

export type LessonWithSteps = LessonRecord & { steps: LessonStepRecord[] };

export type ProgressRecord = {
  id: string;
  userId: string;
  lessonId: string;
  status: LessonProgressStatus;
  currentStep: number;
  completedSteps: number;
  correctExercises: number;
  incorrectExercises: number;
  startedAt: string;
  completedAt: string | null;
  updatedAt: string;
};

export type ExerciseAttemptRecord = {
  id: string;
  progressId: string;
  stepId: string;
  isCorrect: boolean;
  attemptedFrom: string;
  attemptedTo: string;
  createdAt: string;
};

export type UpdateProgressInput = {
  currentStep: number;
  completedSteps: number;
};

export type RecordAttemptInput = {
  attemptedFrom: string;
  attemptedTo: string;
  isCorrect: boolean;
};

export type PublicLesson = LessonRecord;
export type PublicLessonWithSteps = LessonWithSteps;
export type PublicProgress = {
  id: string | null;
  lessonId: string;
  status: LessonProgressStatus;
  currentStep: number;
  completedSteps: number;
  correctExercises: number;
  incorrectExercises: number;
  startedAt: string | null;
  completedAt: string | null;
  updatedAt: string | null;
};
export type PublicAttempt = Omit<ExerciseAttemptRecord, "progressId">;

export function toPublicProgress(progress: ProgressRecord): PublicProgress {
  return {
    id: progress.id,
    lessonId: progress.lessonId,
    status: progress.status,
    currentStep: progress.currentStep,
    completedSteps: progress.completedSteps,
    correctExercises: progress.correctExercises,
    incorrectExercises: progress.incorrectExercises,
    startedAt: progress.startedAt,
    completedAt: progress.completedAt,
    updatedAt: progress.updatedAt,
  };
}

export function notStartedProgress(lessonId: string): PublicProgress {
  return {
    id: null,
    lessonId,
    status: "NOT_STARTED",
    currentStep: 0,
    completedSteps: 0,
    correctExercises: 0,
    incorrectExercises: 0,
    startedAt: null,
    completedAt: null,
    updatedAt: null,
  };
}

export function comparePublishedLessons(a: LessonRecord, b: LessonRecord): number {
  const levelDiff = LEARNING_LEVEL_RANK[a.level] - LEARNING_LEVEL_RANK[b.level];
  if (levelDiff !== 0) return levelDiff;
  return a.order - b.order;
}
