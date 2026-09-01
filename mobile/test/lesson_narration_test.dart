import 'package:ajedrez_inclusivo/features/learning/exercises/exercise_evaluator.dart';
import 'package:ajedrez_inclusivo/features/learning/exercises/exercise_option.dart';
import 'package:ajedrez_inclusivo/features/learning/exercises/exercise_type.dart';
import 'package:ajedrez_inclusivo/features/learning/exercises/lesson_exercise.dart';
import 'package:ajedrez_inclusivo/features/learning/models/learning_enums.dart';
import 'package:ajedrez_inclusivo/features/learning/models/learning_lesson.dart';
import 'package:ajedrez_inclusivo/features/learning/models/learning_lesson_step.dart';
import 'package:ajedrez_inclusivo/features/learning/narration/lesson_narration.dart';
import 'package:ajedrez_inclusivo/features/learning/narration/lesson_narrator.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_output_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/speech_output_service.dart';
import 'package:flutter_test/flutter_test.dart';

const _iso = '2026-08-20T12:00:00.000Z';
const _startFen =
    'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

LearningLessonStep _step({
  String title = '¿Cómo se mueve el caballo?',
  String content =
      'El caballo se mueve formando una L. Puede avanzar dos casillas en una dirección y una hacia un lado.',
  String instruction = '',
  String? fen,
  String? explanation,
  LessonStepType type = LessonStepType.text,
}) {
  return LearningLessonStep(
    id: 's1',
    lessonId: 'l1',
    order: 1,
    type: type,
    title: title,
    instruction: instruction,
    content: content,
    positionFen: fen,
    explanation: explanation,
    createdAt: DateTime.parse(_iso),
    updatedAt: DateTime.parse(_iso),
  );
}

LearningLesson _lesson({
  String title = 'Movimiento del caballo',
  List<LearningLessonStep>? steps,
}) {
  return LearningLesson(
    id: 'l1',
    slug: 'movimiento-del-caballo',
    title: title,
    description: 'Cómo se mueve el caballo.',
    level: LearningLevel.beginner,
    order: 1,
    estimatedMinutes: 10,
    isPublished: true,
    createdAt: DateTime.parse(_iso),
    updatedAt: DateTime.parse(_iso),
    steps: steps ?? [_step()],
  );
}

void main() {
  test('el texto incluye título, paso y contenido', () {
    final text = LessonNarration.build(
      lessonTitle: 'Movimiento del caballo',
      step: _step(),
      stepNumber: 2,
    );
    expect(text, contains('Movimiento del caballo'));
    expect(text, contains('Paso 2'));
    expect(text, contains('¿Cómo se mueve el caballo?'));
    expect(text, contains('El caballo se mueve formando una L'));
    expect(text, isNot(contains('movimiento-del-caballo')));
    expect(text, isNot(contains('s1')));
  });

  test('sin FEN narra el contenido educativo', () {
    final text = LessonNarration.build(
      lessonTitle: 'Introducción al ajedrez',
      step: _step(
        title: 'Qué es el ajedrez',
        content: 'El ajedrez es un juego de estrategia.',
      ),
      stepNumber: 1,
    );
    expect(text, contains('El ajedrez es un juego de estrategia'));
    expect(text, isNot(contains('En el tablero')));
    expect(text, isNot(contains(_startFen)));
  });

  test('el FEN no se lee de forma literal', () {
    final text = LessonNarration.build(
      lessonTitle: 'El movimiento del caballo',
      step: _step(
        title: 'Posición inicial',
        content: 'Observa el caballo de g1.',
        type: LessonStepType.position,
        fen: _startFen,
      ),
      stepNumber: 2,
    );
    expect(text, isNot(contains(_startFen)));
    expect(text, isNot(contains('rnbqkbnr')));
    expect(text, contains('caballo blanco'));
    expect(text, contains('g1'));
    expect(text, contains('b1'));
  });

  test('LessonNarrator habla con prioridad baja y no usa FEN', () async {
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    await output.initialize();
    output.setEnabled(true);
    final narrator = LessonNarrator(output);
    await narrator.narrate(
      lesson: _lesson(),
      step: _step(fen: _startFen, type: LessonStepType.position),
      stepNumber: 2,
    );
    expect(output.spoken, isNotEmpty);
    expect(output.spoken.single, isNot(contains(_startFen)));
    expect(output.spokenPriorities.single, SpeechPriority.low);
  });

  test('LessonNarrator narra el ejercicio sin leer el FEN', () async {
    const exercise = LessonExercise(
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
      explanation: 'El caballo avanza en L.',
      positionFen: _startFen,
    );
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    await output.initialize();
    output.setEnabled(true);
    final narrator = LessonNarrator(output);
    final text = narrator.buildExerciseText(exercise);
    expect(text, contains('Ejercicio'));
    expect(text, contains('¿Qué pieza se mueve en forma de L?'));
    expect(text, contains('Peón, Caballo, Alfil y Torre'));
    expect(text, isNot(contains(_startFen)));

    await narrator.narrateExercise(exercise);
    expect(output.spoken.single, text);

    final result = const ExerciseEvaluator().evaluate(
      exercise: exercise,
      selectedOptionId: 'knight',
    );
    final resultText = narrator.buildExerciseText(exercise, result: result);
    expect(resultText, contains('Correcto'));
    expect(resultText, contains('El caballo avanza en L'));
    expect(resultText, isNot(contains(_startFen)));
  });
}
