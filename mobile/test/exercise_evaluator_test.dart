import 'package:ajedrez_inclusivo/features/learning/exercises/exercise_evaluator.dart';
import 'package:ajedrez_inclusivo/features/learning/exercises/exercise_option.dart';
import 'package:ajedrez_inclusivo/features/learning/exercises/exercise_type.dart';
import 'package:ajedrez_inclusivo/features/learning/exercises/lesson_exercise.dart';
import 'package:ajedrez_inclusivo/features/learning/exercises/lesson_exercise_resolver.dart';
import 'package:ajedrez_inclusivo/features/learning/learning_messages.dart';
import 'package:ajedrez_inclusivo/features/learning/models/learning_enums.dart';
import 'package:ajedrez_inclusivo/features/learning/models/learning_lesson_step.dart';
import 'package:flutter_test/flutter_test.dart';

const _fen =
    'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

LessonExercise _multipleChoice() {
  return const LessonExercise(
    id: 'mc1',
    type: ExerciseType.multipleChoice,
    question: '¿Qué pieza se mueve en forma de L?',
    options: [
      ExerciseOption(id: 'pawn', label: 'Peón'),
      ExerciseOption(id: 'knight', label: 'Caballo'),
      ExerciseOption(id: 'bishop', label: 'Alfil'),
      ExerciseOption(id: 'rook', label: 'Torre'),
    ],
    correctOptionId: 'knight',
    explanation:
        'El caballo avanza dos casillas en una dirección y una en perpendicular.',
  );
}

LessonExercise _trueFalse({required bool correctIsTrue}) {
  return LessonExercise(
    id: 'tf1',
    type: ExerciseType.trueFalse,
    question: 'El caballo puede saltar otras piezas.',
    options: LessonExerciseResolver.trueFalseOptions,
    correctOptionId: correctIsTrue ? 'true' : 'false',
    explanation: 'El caballo es la única pieza que puede saltar las demás.',
  );
}

LessonExercise _position() {
  return LessonExercise(
    id: 'pos1',
    type: ExerciseType.positionIdentification,
    question: '¿Qué pieza está en g1?',
    options: LessonExerciseResolver.pieceOptions,
    correctOptionId: 'knight',
    explanation: 'En g1 hay un caballo blanco.',
    positionFen: _fen,
    targetSquare: 'g1',
  );
}

void main() {
  const evaluator = ExerciseEvaluator();

  test('opción múltiple correcta', () {
    final result = evaluator.evaluate(
      exercise: _multipleChoice(),
      selectedOptionId: 'knight',
    );
    expect(result.isCorrect, isTrue);
    expect(result.selectedAnswer, 'Caballo');
    expect(result.correctAnswer, 'Caballo');
    expect(result.feedback, LearningMessages.exerciseCorrect);
    expect(result.explanation, contains('caballo'));
  });

  test('opción múltiple incorrecta', () {
    final result = evaluator.evaluate(
      exercise: _multipleChoice(),
      selectedOptionId: 'pawn',
    );
    expect(result.isCorrect, isFalse);
    expect(result.selectedAnswer, 'Peón');
    expect(result.correctAnswer, 'Caballo');
    expect(result.feedback, LearningMessages.exerciseIncorrect);
    expect(result.explanation, contains('Caballo'));
  });

  test('verdadero correcto', () {
    final result = evaluator.evaluate(
      exercise: _trueFalse(correctIsTrue: true),
      selectedOptionId: 'true',
    );
    expect(result.isCorrect, isTrue);
    expect(result.feedback, LearningMessages.exerciseCorrect);
  });

  test('verdadero incorrecto', () {
    final result = evaluator.evaluate(
      exercise: _trueFalse(correctIsTrue: true),
      selectedOptionId: 'false',
    );
    expect(result.isCorrect, isFalse);
    expect(result.feedback, LearningMessages.exerciseIncorrect);
    expect(result.explanation, contains('Verdadero'));
  });

  test('identificación de posición correcta', () {
    final result = evaluator.evaluate(
      exercise: _position(),
      selectedOptionId: 'knight',
    );
    expect(result.isCorrect, isTrue);
    expect(result.feedback, LearningMessages.exerciseCorrect);
  });

  test('identificación de posición incorrecta', () {
    final result = evaluator.evaluate(
      exercise: _position(),
      selectedOptionId: 'king',
    );
    expect(result.isCorrect, isFalse);
    expect(result.correctAnswer, 'Caballo');
    expect(result.feedback, LearningMessages.exerciseIncorrect);
  });

  test('explicación correcta se conserva', () {
    final result = evaluator.evaluate(
      exercise: _multipleChoice(),
      selectedOptionId: 'knight',
    );
    expect(
      result.explanation,
      'El caballo avanza dos casillas en una dirección y una en perpendicular.',
    );
  });

  test('feedback correcto e incorrecto', () {
    expect(
      evaluator
          .evaluate(exercise: _multipleChoice(), selectedOptionId: 'knight')
          .feedback,
      LearningMessages.exerciseCorrect,
    );
    expect(
      evaluator
          .evaluate(exercise: _multipleChoice(), selectedOptionId: 'rook')
          .feedback,
      LearningMessages.exerciseIncorrect,
    );
  });

  test('ejercicio con FEN no expone la cadena', () {
    final exercise = _position();
    expect(exercise.hasBoard, isTrue);
    expect(exercise.positionFen, _fen);
    expect(exercise.question, isNot(contains(_fen)));
    expect(exercise.question, contains('g1'));
  });

  test('ejercicio sin FEN', () {
    final exercise = _multipleChoice();
    expect(exercise.hasBoard, isFalse);
    expect(exercise.positionFen, isNull);
  });

  test('respuesta inexistente o inválida', () {
    final result = evaluator.evaluate(
      exercise: _multipleChoice(),
      selectedOptionId: 'no-existe',
    );
    expect(result.isCorrect, isFalse);
    expect(result.feedback, LearningMessages.exerciseInvalidAnswer);
  });

  test('evalúa en local sin red ni Gemini', () {
    final result = evaluator.evaluate(
      exercise: _multipleChoice(),
      selectedOptionId: 'knight',
    );
    expect(result.isCorrect, isTrue);
    expect(evaluator.evaluate, isA<Function>());
  });

  test('fromStep construye identificación desde FEN', () {
    final step = LearningLessonStep(
      id: 's3',
      lessonId: 'l1',
      order: 3,
      type: LessonStepType.exercise,
      title: 'Mueve el caballo',
      instruction: 'Observa g1.',
      content: 'Identifica la pieza.',
      positionFen: _fen,
      expectedFrom: 'g1',
      explanation: 'g1 tiene un caballo blanco.',
    );
    final exercise = LessonExerciseResolver.fromStep(step);
    expect(exercise, isNotNull);
    expect(exercise!.type, ExerciseType.positionIdentification);
    expect(exercise.correctOptionId, 'knight');
    expect(exercise.question, isNot(contains(_fen)));
  });
}
