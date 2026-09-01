import 'exercise_option.dart';
import 'exercise_type.dart';

class LessonExercise {
  const LessonExercise({
    required this.id,
    required this.type,
    required this.question,
    required this.options,
    required this.correctOptionId,
    required this.explanation,
    this.positionFen,
    this.targetSquare,
  });

  final String id;
  final ExerciseType type;
  final String question;
  final List<ExerciseOption> options;
  final String correctOptionId;
  final String explanation;
  final String? positionFen;
  final String? targetSquare;

  ExerciseOption? get correctOption {
    for (final option in options) {
      if (option.id == correctOptionId) return option;
    }
    return null;
  }

  String get correctLabel => correctOption?.label ?? '';

  bool get hasBoard =>
      positionFen != null && positionFen!.trim().isNotEmpty;
}
