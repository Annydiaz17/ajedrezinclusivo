import 'dart:convert';

import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/learning/learning_messages.dart';
import 'package:ajedrez_inclusivo/features/learning/models/learning_enums.dart';
import 'package:ajedrez_inclusivo/features/learning/models/learning_lesson.dart';
import 'package:ajedrez_inclusivo/features/learning/models/learning_lesson_step.dart';
import 'package:ajedrez_inclusivo/features/learning/models/user_lesson_progress.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_controller.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_service.dart';
import 'package:ajedrez_inclusivo/features/learning/services/lesson_position_parser.dart';
import 'package:ajedrez_inclusivo/models/chess_piece.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _iso = '2026-08-20T12:00:00.000Z';

Map<String, dynamic> _lessonJson({
  String id = 'l1',
  String slug = 'introduccion-al-ajedrez',
  List<Map<String, dynamic>>? steps,
}) {
  return {
    'id': id,
    'slug': slug,
    'title': 'Introducción al ajedrez',
    'description': 'Qué es el ajedrez.',
    'level': 'BEGINNER',
    'order': 1,
    'estimatedMinutes': 5,
    'isPublished': true,
    'createdAt': _iso,
    'updatedAt': _iso,
    'steps': ?steps,
  };
}

Map<String, dynamic> _stepJson({
  String id = 's1',
  String lessonId = 'l1',
  String type = 'TEXT',
}) {
  return {
    'id': id,
    'lessonId': lessonId,
    'order': 1,
    'type': type,
    'title': 'Qué es el ajedrez',
    'instruction': 'Lee esta introducción.',
    'content': 'El ajedrez es un juego de estrategia.',
    'positionFen': null,
    'expectedFrom': null,
    'expectedTo': null,
    'explanation': null,
    'createdAt': _iso,
    'updatedAt': _iso,
  };
}

Map<String, dynamic> _progressJson({
  String? id = 'p1',
  String status = 'IN_PROGRESS',
  int currentStep = 1,
  int completedSteps = 0,
  int correct = 0,
  int incorrect = 0,
}) {
  return {
    'id': id,
    'lessonId': 'l1',
    'status': status,
    'currentStep': currentStep,
    'completedSteps': completedSteps,
    'correctExercises': correct,
    'incorrectExercises': incorrect,
    'startedAt': status == 'NOT_STARTED' ? null : _iso,
    'completedAt': status == 'COMPLETED' ? _iso : null,
    'updatedAt': status == 'NOT_STARTED' ? null : _iso,
  };
}

http.Response _json(Object body, [int status = 200]) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

LearningService serviceWith(MockClient client) {
  return LearningService(
    ApiClient(client: client, baseUrl: 'http://localhost:3001'),
  );
}

AuthController authWith(
  ApiClient api, {
  AuthStatus status = AuthStatus.authenticated,
}) {
  final auth = AuthController(
    service: AuthService(client: api, tokenStore: MemoryTokenStore()),
    restoreOnStart: false,
    initialStatus: status,
  );
  addTearDown(auth.dispose);
  return auth;
}

void main() {
  test('Lesson.fromJson', () {
    final lesson = LearningLesson.fromJson(
      _lessonJson(steps: [_stepJson()]),
    );
    expect(lesson.id, 'l1');
    expect(lesson.slug, 'introduccion-al-ajedrez');
    expect(lesson.level, LearningLevel.beginner);
    expect(lesson.steps, hasLength(1));
    expect(lesson.semanticLabel, contains('Introducción al ajedrez'));
  });

  test('LessonStep.fromJson', () {
    final step = LearningLessonStep.fromJson(_stepJson(type: 'EXERCISE'));
    expect(step.type, LessonStepType.exercise);
    expect(step.title, 'Qué es el ajedrez');
    expect(step.semanticLabel, contains('Lee esta introducción'));
  });

  test('Progress.fromJson', () {
    final progress = UserLessonProgress.fromJson(_progressJson());
    expect(progress.status, LessonProgressStatus.inProgress);
    expect(progress.currentStep, 1);
    expect(progress.id, 'p1');

    final pending = UserLessonProgress.fromJson(
      _progressJson(id: null, status: 'NOT_STARTED', currentStep: 0),
    );
    expect(pending.status, LessonProgressStatus.notStarted);
    expect(pending.id, isNull);
    expect(pending.startedAt, isNull);
  });

  test('LearningService carga el catálogo', () async {
    final service = serviceWith(
      MockClient((request) async {
        expect(request.url.path, '/api/learning/lessons');
        expect(request.method, 'GET');
        return _json({
          'lessons': [_lessonJson(), _lessonJson(id: 'l2', slug: 'las-piezas')],
        });
      }),
    );
    final lessons = await service.getLessons();
    expect(lessons, hasLength(2));
    expect(lessons.first.slug, 'introduccion-al-ajedrez');
  });

  test('LearningService carga el detalle', () async {
    final service = serviceWith(
      MockClient((request) async {
        expect(request.url.path, '/api/learning/lessons/l1');
        return _json({
          'lesson': _lessonJson(steps: [_stepJson()]),
        });
      }),
    );
    final lesson = await service.getLesson('l1');
    expect(lesson.steps, hasLength(1));
  });

  test('LearningService inicia lección', () async {
    final service = serviceWith(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/learning/lessons/l1/start');
        return _json({'progress': _progressJson()});
      }),
    );
    final progress = await service.startLesson('l1');
    expect(progress.status, LessonProgressStatus.inProgress);
  });

  test('LearningService actualiza progreso', () async {
    final service = serviceWith(
      MockClient((request) async {
        expect(request.method, 'PUT');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['currentStep'], 2);
        expect(body['completedSteps'], 1);
        expect(body.containsKey('userId'), isFalse);
        return _json({
          'progress': _progressJson(currentStep: 2, completedSteps: 1),
        });
      }),
    );
    final progress = await service.updateProgress(
      lessonId: 'l1',
      currentStep: 2,
      completedSteps: 1,
    );
    expect(progress.currentStep, 2);
    expect(progress.completedSteps, 1);
  });

  test('LearningService completa lección', () async {
    final service = serviceWith(
      MockClient((request) async {
        expect(request.url.path, '/api/learning/lessons/l1/complete');
        return _json({'progress': _progressJson(status: 'COMPLETED')});
      }),
    );
    final progress = await service.completeLesson('l1');
    expect(progress.status, LessonProgressStatus.completed);
  });

  test('LearningService registra ejercicio', () async {
    final service = serviceWith(
      MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/learning/lessons/l1/steps/s3/attempt');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['attemptedFrom'], 'g1');
        expect(body['attemptedTo'], 'f3');
        expect(body['isCorrect'], true);
        return _json({
          'attempt': {
            'id': 'a1',
            'stepId': 's3',
            'isCorrect': true,
            'attemptedFrom': 'g1',
            'attemptedTo': 'f3',
            'createdAt': _iso,
          },
          'progress': _progressJson(correct: 1),
        });
      }),
    );
    final result = await service.recordExerciseAttempt(
      lessonId: 'l1',
      stepId: 's3',
      attemptedFrom: 'g1',
      attemptedTo: 'f3',
      isCorrect: true,
    );
    expect(result.attempt.isCorrect, isTrue);
    expect(result.progress.correctExercises, 1);
  });

  test('invitado puede cargar contenido público', () async {
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.headers['Authorization'], isNull);
        return _json({
          'lessons': [_lessonJson()],
        });
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authWith(api, status: AuthStatus.guest);
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);
    await learning.loadCatalog();
    expect(learning.loaded, isTrue);
    expect(learning.lessons, hasLength(1));
    expect(learning.canPersistProgress, isFalse);
  });

  test('invitado no guarda progreso remoto', () async {
    var called = false;
    final api = ApiClient(
      client: MockClient((request) async {
        called = true;
        return _json({'progress': _progressJson()});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authWith(api, status: AuthStatus.guest);
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);
    final progress = await learning.startLesson('l1');
    expect(progress, isNull);
    expect(called, isFalse);
    expect(learning.guestMessage, LearningMessages.saveRequiresAccount);
  });

  test('error de red', () async {
    final service = serviceWith(
      MockClient((request) async {
        throw Exception('socket');
      }),
    );
    expect(service.getLessons(), throwsA(isA<ApiException>()));
  });

  test('401', () async {
    final service = serviceWith(
      MockClient((request) async {
        return _json({'message': 'No autorizado.'}, 401);
      }),
    );
    expect(
      service.getProgress(),
      throwsA(
        isA<ApiException>().having((error) => error.statusCode, 'status', 401),
      ),
    );
  });

  test('enums', () {
    expect(learningLevelFromApi('ELEMENTARY'), LearningLevel.elementary);
    expect(learningLevelToApi(LearningLevel.advanced), 'ADVANCED');
    expect(lessonStepTypeFromApi('POSITION'), LessonStepType.position);
    expect(lessonStepTypeToApi(LessonStepType.quiz), 'QUIZ');
    expect(
      lessonProgressStatusFromApi('COMPLETED'),
      LessonProgressStatus.completed,
    );
    expect(
      lessonProgressStatusToApi(LessonProgressStatus.notStarted),
      'NOT_STARTED',
    );
  });

  test('LearningController inicia y completa con cuenta', () async {
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path.endsWith('/start')) {
          return _json({'progress': _progressJson()});
        }
        if (request.url.path.endsWith('/complete')) {
          return _json({'progress': _progressJson(status: 'COMPLETED')});
        }
        return _json({'lessons': [_lessonJson()]});
      }),
      baseUrl: 'http://localhost:3001',
    );
    api.authToken = 'token';
    final auth = authWith(api);
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);
    await learning.loadCatalog();
    final started = await learning.startLesson('l1');
    expect(started?.status, LessonProgressStatus.inProgress);
    final completed = await learning.completeLesson('l1');
    expect(completed?.status, LessonProgressStatus.completed);
  });

  test('LessonPositionParser convierte FEN visual', () {
    const fen =
        'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
    final position = const LessonPositionParser().tryParse(fen);
    expect(position, isNotNull);
    expect(position!.pieceAtAlgebraic('e1')?.type, PieceType.king);
    expect(position.pieceAtAlgebraic('e1')?.color, PieceColor.white);
    expect(position.pieceAtAlgebraic('g1')?.type, PieceType.knight);
    expect(position.pieceAtAlgebraic('e8')?.color, PieceColor.black);
    expect(const LessonPositionParser().tryParse(null), isNull);
    expect(const LessonPositionParser().tryParse('8/8'), isNull);
  });

  test('invitado no llama a updateProgress remoto', () async {
    var called = false;
    final api = ApiClient(
      client: MockClient((request) async {
        called = true;
        return _json({'progress': _progressJson()});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authWith(api, status: AuthStatus.guest);
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);
    final progress = await learning.updateProgress(
      lessonId: 'l1',
      currentStep: 2,
      completedSteps: 1,
    );
    expect(progress, isNull);
    expect(called, isFalse);
  });

  test('401 de progreso no cierra sesión', () async {
    var unauthorized = false;
    final api = ApiClient(
      client: MockClient((request) async {
        return _json({'message': 'No autorizado.'}, 401);
      }),
      baseUrl: 'http://localhost:3001',
    );
    api.onUnauthorized = () => unauthorized = true;
    api.authToken = 'token';
    final auth = authWith(api);
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);
    final progress = await learning.updateProgress(
      lessonId: 'l1',
      currentStep: 2,
      completedSteps: 1,
    );
    expect(progress, isNull);
    expect(unauthorized, isFalse);
    expect(auth.status, AuthStatus.authenticated);
    expect(learning.sessionMessage, LearningMessages.sessionUnavailable);
  });

  test('error de red al sincronizar no bloquea', () async {
    final api = ApiClient(
      client: MockClient((request) async {
        throw Exception('socket');
      }),
      baseUrl: 'http://localhost:3001',
    );
    api.authToken = 'token';
    final auth = authWith(api);
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);
    final progress = await learning.updateProgress(
      lessonId: 'l1',
      currentStep: 2,
      completedSteps: 1,
    );
    expect(progress, isNull);
    expect(learning.syncMessage, LearningMessages.syncFailed);
  });

  test('invitado al completar no guarda remoto', () async {
    var called = false;
    final api = ApiClient(
      client: MockClient((request) async {
        called = true;
        return _json({'progress': _progressJson(status: 'COMPLETED')});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authWith(api, status: AuthStatus.guest);
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);
    final progress = await learning.completeLesson('l1');
    expect(progress, isNull);
    expect(called, isFalse);
    expect(learning.guestMessage, LearningMessages.guestFinished);
  });
}
