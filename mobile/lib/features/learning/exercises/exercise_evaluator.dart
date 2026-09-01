import '../learning_messages.dart';
import 'exercise_option.dart';
import 'exercise_result.dart';
import 'lesson_exercise.dart';

/// Evalúa una respuesta en el dispositivo. Sin red, Gemini ni backend.
class ExerciseEvaluator {
  const ExerciseEvaluator();

  ExerciseResult evaluate({
    required LessonExercise exercise,
    required String selectedOptionId,
  }) {
    final selected = _find(exercise, selectedOptionId);
    final correct = exercise.correctOption;
    if (selected == null || correct == null) {
      return ExerciseResult(
        isCorrect: false,
        selectedAnswer: selectedOptionId,
        correctAnswer: exercise.correctLabel,
        feedback: LearningMessages.exerciseInvalidAnswer,
        explanation: exercise.explanation,
      );
    }

    final isCorrect = selected.id == correct.id;
    if (isCorrect) {
      return ExerciseResult(
        isCorrect: true,
        selectedAnswer: selected.label,
        correctAnswer: correct.label,
        feedback: LearningMessages.exerciseCorrect,
        explanation: exercise.explanation,
      );
    }

    return ExerciseResult(
      isCorrect: false,
      selectedAnswer: selected.label,
      correctAnswer: correct.label,
      feedback: LearningMessages.exerciseIncorrect,
      explanation:
          'La respuesta correcta es ${correct.label}. ${exercise.explanation}',
    );
  }

  ExerciseOption? _find(LessonExercise exercise, String id) {
    for (final option in exercise.options) {
      if (option.id == id) return option;
    }
    return null;
  }
}
