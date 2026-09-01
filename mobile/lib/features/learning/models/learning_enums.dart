enum LearningLevel {
  beginner,
  elementary,
  intermediate,
  advanced,
}

enum LessonStepType {
  text,
  explanation,
  position,
  exercise,
  quiz,
}

enum LessonProgressStatus {
  notStarted,
  inProgress,
  completed,
}

enum LearningViewState {
  idle,
  loading,
  loaded,
  error,
}

LearningLevel learningLevelFromApi(String? value) {
  return switch (value?.toUpperCase()) {
    'ELEMENTARY' => LearningLevel.elementary,
    'INTERMEDIATE' => LearningLevel.intermediate,
    'ADVANCED' => LearningLevel.advanced,
    _ => LearningLevel.beginner,
  };
}

String learningLevelToApi(LearningLevel level) => switch (level) {
      LearningLevel.beginner => 'BEGINNER',
      LearningLevel.elementary => 'ELEMENTARY',
      LearningLevel.intermediate => 'INTERMEDIATE',
      LearningLevel.advanced => 'ADVANCED',
    };

LessonStepType lessonStepTypeFromApi(String? value) {
  return switch (value?.toUpperCase()) {
    'EXPLANATION' => LessonStepType.explanation,
    'POSITION' => LessonStepType.position,
    'EXERCISE' => LessonStepType.exercise,
    'QUIZ' => LessonStepType.quiz,
    _ => LessonStepType.text,
  };
}

String lessonStepTypeToApi(LessonStepType type) => switch (type) {
      LessonStepType.text => 'TEXT',
      LessonStepType.explanation => 'EXPLANATION',
      LessonStepType.position => 'POSITION',
      LessonStepType.exercise => 'EXERCISE',
      LessonStepType.quiz => 'QUIZ',
    };

LessonProgressStatus lessonProgressStatusFromApi(String? value) {
  return switch (value?.toUpperCase()) {
    'IN_PROGRESS' => LessonProgressStatus.inProgress,
    'COMPLETED' => LessonProgressStatus.completed,
    _ => LessonProgressStatus.notStarted,
  };
}

String lessonProgressStatusToApi(LessonProgressStatus status) => switch (status) {
      LessonProgressStatus.notStarted => 'NOT_STARTED',
      LessonProgressStatus.inProgress => 'IN_PROGRESS',
      LessonProgressStatus.completed => 'COMPLETED',
    };

String learningLevelLabel(LearningLevel level) => switch (level) {
      LearningLevel.beginner => 'Principiante',
      LearningLevel.elementary => 'Elemental',
      LearningLevel.intermediate => 'Intermedio',
      LearningLevel.advanced => 'Avanzado',
    };
