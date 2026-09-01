import '../../../models/chess_piece.dart';
import '../models/learning_enums.dart';
import '../models/learning_lesson.dart';
import '../models/learning_lesson_step.dart';
import '../services/lesson_position_parser.dart';
import 'exercise_option.dart';
import 'exercise_type.dart';
import 'lesson_exercise.dart';

/// Resuelve un paso EXERCISE/QUIZ a un ejercicio local. Sin red.
class LessonExerciseResolver {
  LessonExerciseResolver._();

  static final _square = RegExp(r'\b([a-h][1-8])\b', caseSensitive: false);

  static LessonExercise? resolve({
    required LearningLesson lesson,
    required LearningLessonStep step,
  }) {
    final byId = catalog[step.id];
    if (byId != null) return byId;
    final byKey = catalog['${lesson.slug}:${step.order}'];
    if (byKey != null) return byKey;
    return fromStep(step);
  }

  static List<LearningLessonStep> extraSteps(LearningLesson lesson) {
    return extrasBySlug[lesson.slug] ?? const [];
  }

  static List<LearningLessonStep> pagesFor(LearningLesson lesson) {
    final extras = extraSteps(lesson).where(
      (extra) => !lesson.steps.any((step) => step.id == extra.id),
    );
    return [...lesson.steps, ...extras];
  }

  static LessonExercise? fromStep(LearningLessonStep step) {
    if (step.type != LessonStepType.exercise &&
        step.type != LessonStepType.quiz) {
      return null;
    }
    final fen = step.positionFen?.trim();
    if (fen == null || fen.isEmpty) return null;
    final square = (step.expectedFrom ?? _firstSquare(step))?.toLowerCase();
    if (square == null) return null;
    final piece = const LessonPositionParser()
        .tryParse(fen)
        ?.pieceAtAlgebraic(square);
    if (piece == null) return null;
    return LessonExercise(
      id: step.id,
      type: ExerciseType.positionIdentification,
      question: '¿Qué pieza está en $square?',
      options: pieceOptions,
      correctOptionId: piece.type.name,
      explanation: step.explanation?.trim().isNotEmpty == true
          ? step.explanation!.trim()
          : 'En $square hay un ${piece.accessibilityLabel}.',
      positionFen: fen,
      targetSquare: square,
    );
  }

  static String? _firstSquare(LearningLessonStep step) {
    final haystack =
        '${step.instruction} ${step.content} ${step.title} ${step.explanation ?? ''}';
    return _square.firstMatch(haystack.toLowerCase())?.group(1);
  }

  static String _cap(String value) {
    if (value.isEmpty) return value;
    return '${value[0].toUpperCase()}${value.substring(1)}';
  }

  static List<ExerciseOption> get pieceOptions => [
        for (final type in PieceType.values)
          ExerciseOption(id: type.name, label: _cap(type.label)),
      ];

  static const trueFalseOptions = [
    ExerciseOption(id: 'true', label: 'Verdadero', value: 'true'),
    ExerciseOption(id: 'false', label: 'Falso', value: 'false'),
  ];

  static final Map<String, LessonExercise> catalog = {
    'local-mc-knight': LessonExercise(
      id: 'local-mc-knight',
      type: ExerciseType.multipleChoice,
      question: '¿Qué pieza se mueve en forma de L?',
      options: const [
        ExerciseOption(id: 'pawn', label: 'Peón'),
        ExerciseOption(id: 'knight', label: 'Caballo'),
        ExerciseOption(id: 'bishop', label: 'Alfil'),
        ExerciseOption(id: 'rook', label: 'Torre'),
      ],
      correctOptionId: 'knight',
      explanation:
          'El caballo avanza dos casillas en una dirección y una en perpendicular.',
    ),
    'local-tf-knight': LessonExercise(
      id: 'local-tf-knight',
      type: ExerciseType.trueFalse,
      question: 'El caballo puede saltar otras piezas.',
      options: trueFalseOptions,
      correctOptionId: 'true',
      explanation: 'El caballo es la única pieza que puede saltar las demás.',
    ),
    'local-tf-intro': LessonExercise(
      id: 'local-tf-intro',
      type: ExerciseType.trueFalse,
      question: 'El alfil puede moverse únicamente en línea recta.',
      options: trueFalseOptions,
      correctOptionId: 'false',
      explanation:
          'El alfil se mueve en diagonal, no en línea recta de filas o columnas.',
    ),
  };

  static final Map<String, List<LearningLessonStep>> extrasBySlug = {
    'movimiento-del-caballo': [
      LearningLessonStep(
        id: 'local-mc-knight',
        lessonId: 'local',
        order: 90,
        type: LessonStepType.quiz,
        title: 'Pregunta',
        instruction: 'Elige la respuesta correcta.',
        content: '¿Qué pieza se mueve en forma de L?',
      ),
      LearningLessonStep(
        id: 'local-tf-knight',
        lessonId: 'local',
        order: 91,
        type: LessonStepType.quiz,
        title: 'Verdadero o falso',
        instruction: 'Indica si la afirmación es verdadera o falsa.',
        content: 'El caballo puede saltar otras piezas.',
      ),
    ],
  };
}
