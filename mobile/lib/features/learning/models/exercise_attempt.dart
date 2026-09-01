import 'user_lesson_progress.dart';

class ExerciseAttempt {
  const ExerciseAttempt({
    required this.id,
    required this.stepId,
    required this.isCorrect,
    required this.attemptedFrom,
    required this.attemptedTo,
    required this.createdAt,
  });

  final String id;
  final String stepId;
  final bool isCorrect;
  final String attemptedFrom;
  final String attemptedTo;
  final DateTime createdAt;

  String get semanticLabel => isCorrect
      ? 'Intento correcto de $attemptedFrom a $attemptedTo.'
      : 'Intento incorrecto de $attemptedFrom a $attemptedTo.';

  factory ExerciseAttempt.fromJson(Map<String, dynamic> json) {
    return ExerciseAttempt(
      id: json['id'] as String? ?? '',
      stepId: json['stepId'] as String? ?? '',
      isCorrect: json['isCorrect'] == true,
      attemptedFrom: json['attemptedFrom'] as String? ?? '',
      attemptedTo: json['attemptedTo'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class ExerciseAttemptResult {
  const ExerciseAttemptResult({
    required this.attempt,
    required this.progress,
  });

  final ExerciseAttempt attempt;
  final UserLessonProgress progress;
}
