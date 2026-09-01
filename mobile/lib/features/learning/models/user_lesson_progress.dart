import '../learning_messages.dart';
import 'learning_enums.dart';

class UserLessonProgress {
  const UserLessonProgress({
    this.id,
    required this.lessonId,
    required this.status,
    required this.currentStep,
    required this.completedSteps,
    required this.correctExercises,
    required this.incorrectExercises,
    this.startedAt,
    this.completedAt,
    this.updatedAt,
  });

  final String? id;
  final String lessonId;
  final LessonProgressStatus status;
  final int currentStep;
  final int completedSteps;
  final int correctExercises;
  final int incorrectExercises;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? updatedAt;

  bool get isStarted => status != LessonProgressStatus.notStarted;
  bool get isCompleted => status == LessonProgressStatus.completed;

  String get statusLabel => switch (status) {
        LessonProgressStatus.notStarted => LearningMessages.notStarted,
        LessonProgressStatus.inProgress => LearningMessages.inProgress,
        LessonProgressStatus.completed => LearningMessages.completed,
      };

  String get semanticLabel =>
      'Progreso: $statusLabel. Paso $currentStep. Completados $completedSteps. '
      'Aciertos $correctExercises. Errores $incorrectExercises.';

  factory UserLessonProgress.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String?;
    return UserLessonProgress(
      id: id == null || id.isEmpty ? null : id,
      lessonId: json['lessonId'] as String? ?? '',
      status: lessonProgressStatusFromApi(json['status'] as String?),
      currentStep: (json['currentStep'] as num?)?.toInt() ?? 0,
      completedSteps: (json['completedSteps'] as num?)?.toInt() ?? 0,
      correctExercises: (json['correctExercises'] as num?)?.toInt() ?? 0,
      incorrectExercises: (json['incorrectExercises'] as num?)?.toInt() ?? 0,
      startedAt: _parseDate(json['startedAt']),
      completedAt: _parseDate(json['completedAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  factory UserLessonProgress.notStarted(String lessonId) {
    return UserLessonProgress(
      lessonId: lessonId,
      status: LessonProgressStatus.notStarted,
      currentStep: 0,
      completedSteps: 0,
      correctExercises: 0,
      incorrectExercises: 0,
    );
  }
}

DateTime? _parseDate(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value);
}
