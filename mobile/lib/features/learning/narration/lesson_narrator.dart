import '../../voice/services/speech_output_service.dart';
import '../exercises/exercise_result.dart';
import '../exercises/lesson_exercise.dart';
import '../models/learning_lesson.dart';
import '../models/learning_lesson_step.dart';
import 'lesson_narration.dart';

/// Narra un paso educativo. No conoce flutter_tts ni Gemini.
class LessonNarrator {
  LessonNarrator(this._output);

  final SpeechOutputService _output;

  String buildText({
    required LearningLesson lesson,
    required LearningLessonStep step,
    required int stepNumber,
  }) {
    return LessonNarration.build(
      lessonTitle: lesson.title,
      step: step,
      stepNumber: stepNumber,
    );
  }

  String buildExerciseText(
    LessonExercise exercise, {
    ExerciseResult? result,
  }) {
    if (result != null) {
      return LessonNarration.withoutFen(
        '${result.feedback}. ${result.explanation}',
      );
    }
    final labels = exercise.options.map((option) => option.label).toList();
    var optionsText = '';
    if (labels.length == 1) {
      optionsText = labels.first;
    } else if (labels.length == 2) {
      optionsText = '${labels.first} y ${labels.last}';
    } else if (labels.isNotEmpty) {
      optionsText =
          '${labels.sublist(0, labels.length - 1).join(', ')} y ${labels.last}';
    }
    return LessonNarration.withoutFen(
      'Ejercicio. ${exercise.question} Opciones: $optionsText.',
    );
  }

  Future<void> narrate({
    required LearningLesson lesson,
    required LearningLessonStep step,
    required int stepNumber,
  }) {
    return _speak(
      buildText(lesson: lesson, step: step, stepNumber: stepNumber),
    );
  }

  Future<void> narrateExercise(
    LessonExercise exercise, {
    ExerciseResult? result,
  }) {
    return _speak(buildExerciseText(exercise, result: result));
  }

  Future<void> _speak(String text) {
    if (text.isEmpty) return Future.value();
    if (_output.lastSpoken == text) {
      return _output.repeatLast();
    }
    return _output.speak(text, priority: SpeechPriority.low);
  }

  Future<void> stop() => _output.stop();
}
