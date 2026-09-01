import 'dart:convert';

import 'package:ajedrez_inclusivo/core/accessibility/accessibility_controller.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_scope.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_settings.dart';
import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/core/theme/app_theme.dart';
import 'package:ajedrez_inclusivo/core/theme/app_tokens.dart';
import 'package:ajedrez_inclusivo/features/auth/auth_scope.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/learning/learning_messages.dart';
import 'package:ajedrez_inclusivo/features/learning/learning_scope.dart';
import 'package:ajedrez_inclusivo/features/learning/lesson_screen.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/lesson_progress_repository.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/lesson_progress_store.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_controller.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_output_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _iso = '2026-08-20T12:00:00.000Z';

Map<String, dynamic> _stepJson({
  required String id,
  required int order,
  required String type,
  required String title,
  required String content,
}) {
  return {
    'id': id,
    'lessonId': 'l1',
    'order': order,
    'type': type,
    'title': title,
    'instruction': 'Lee este paso.',
    'content': content,
    'positionFen': null,
    'expectedFrom': null,
    'expectedTo': null,
    'explanation': null,
    'createdAt': _iso,
    'updatedAt': _iso,
  };
}

Map<String, dynamic> _lessonJson(List<Map<String, dynamic>> steps) {
  return {
    'id': 'l1',
    'slug': 'introduccion-al-ajedrez',
    'title': 'Introducción al ajedrez',
    'description': 'Practica con progreso local.',
    'level': 'BEGINNER',
    'order': 1,
    'estimatedMinutes': 5,
    'isPublished': true,
    'createdAt': _iso,
    'updatedAt': _iso,
    'steps': steps,
  };
}

final _textSteps = [
  _stepJson(
    id: 's1',
    order: 1,
    type: 'TEXT',
    title: 'Qué es el ajedrez',
    content: 'El ajedrez es un juego de estrategia.',
  ),
  _stepJson(
    id: 's2',
    order: 2,
    type: 'TEXT',
    title: 'El objetivo',
    content: 'Gana quien da jaque mate.',
  ),
];

final _exerciseLesson = [
  _stepJson(
    id: 'local-mc-knight',
    order: 1,
    type: 'QUIZ',
    title: 'Pregunta',
    content: '¿Qué pieza se mueve en forma de L?',
  ),
  _stepJson(
    id: 's2',
    order: 2,
    type: 'TEXT',
    title: 'Siguiente contenido',
    content: 'Puedes seguir leyendo.',
  ),
];

http.Response _json(Object body, [int status = 200]) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  AuthController authFor(
    ApiClient api, {
    AuthStatus status = AuthStatus.guest,
  }) {
    if (status == AuthStatus.authenticated) {
      api.authToken = 'token';
    }
    final auth = AuthController(
      service: AuthService(client: api, tokenStore: MemoryTokenStore()),
      restoreOnStart: false,
      initialStatus: status,
    );
    addTearDown(auth.dispose);
    return auth;
  }

  ApiClient apiTracking(
    List<String> paths,
    Map<String, dynamic> lesson, {
    Object? Function(http.Request request)? failOn,
  }) {
    return ApiClient(
      client: MockClient((request) async {
        paths.add('${request.method} ${request.url.path}');
        final failure = failOn?.call(request);
        if (failure is Exception) throw failure;
        if (failure is http.Response) return failure;
        if (request.url.path == '/api/learning/lessons/l1') {
          return _json({'lesson': lesson});
        }
        if (request.url.path == '/api/learning/progress') {
          return _json({'progress': <Object>[]});
        }
        if (request.url.path == '/api/learning/lessons/l1/progress' &&
            request.method == 'GET') {
          return _json({
            'progress': {
              'id': null,
              'lessonId': 'l1',
              'status': 'NOT_STARTED',
              'currentStep': 0,
              'completedSteps': 0,
              'correctExercises': 0,
              'incorrectExercises': 0,
              'startedAt': null,
              'completedAt': null,
              'updatedAt': null,
            },
          });
        }
        if (request.url.path.endsWith('/start')) {
          return _json({
            'progress': {
              'id': 'p1',
              'lessonId': 'l1',
              'status': 'IN_PROGRESS',
              'currentStep': 1,
              'completedSteps': 0,
              'correctExercises': 0,
              'incorrectExercises': 0,
              'startedAt': _iso,
              'completedAt': null,
              'updatedAt': _iso,
            },
          });
        }
        if (request.method == 'PUT') {
          return _json({
            'progress': {
              'id': 'p1',
              'lessonId': 'l1',
              'status': 'IN_PROGRESS',
              'currentStep': 2,
              'completedSteps': 1,
              'correctExercises': 0,
              'incorrectExercises': 0,
              'startedAt': _iso,
              'completedAt': null,
              'updatedAt': _iso,
            },
          });
        }
        if (request.url.path.endsWith('/complete')) {
          return _json({
            'progress': {
              'id': 'p1',
              'lessonId': 'l1',
              'status': 'COMPLETED',
              'currentStep': 2,
              'completedSteps': 2,
              'correctExercises': 0,
              'incorrectExercises': 0,
              'startedAt': _iso,
              'completedAt': _iso,
              'updatedAt': _iso,
            },
          });
        }
        return _json({'message': 'no'}, 404);
      }),
      baseUrl: 'http://localhost:3001',
    );
  }

  Future<int> pumpLesson(
    WidgetTester tester, {
    required List<String> paths,
    required Map<String, dynamic> lesson,
    required LessonProgressRepository localProgress,
    AuthStatus status = AuthStatus.guest,
    AccessibilityController? a11y,
    Object? Function(http.Request request)? failOn,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final accessibility = a11y ??
        AccessibilityController(
          const AccessibilitySettings(voiceEnabled: false),
        );
    if (a11y == null) addTearDown(accessibility.dispose);
    final api = apiTracking(paths, lesson, failOn: failOn);
    final auth = authFor(api, status: status);
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
      localProgress: localProgress,
    );
    addTearDown(learning.dispose);
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);

    await tester.pumpWidget(
      AccessibilityScope(
        controller: accessibility,
        child: AuthScope(
          controller: auth,
          child: LearningScope(
            controller: learning,
            child: MaterialApp(
              theme: AppTheme.fromSettings(accessibility.settings),
              builder: (context, child) {
                final media = MediaQuery.of(context);
                return MediaQuery(
                  data: media.copyWith(
                    textScaler: TextScaler.linear(
                      accessibility.settings.textScale.factor,
                    ),
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: LessonScreen(lessonId: 'l1', speechOutput: output),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return paths.length;
  }

  testWidgets('progreso visible y porcentaje inicial', (tester) async {
    final paths = <String>[];
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson(_textSteps),
      localProgress: LocalLessonProgressRepository(MemoryLessonProgressStore()),
    );
    expect(find.text(LearningMessages.progressTitle), findsOneWidget);
    expect(find.text('0 de 2 pasos'), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp('Progreso de la lección: 0 por ciento'),
      ),
      findsWidgets,
    );
    expect(paths.any((path) => path.contains('/api/ai')), isFalse);
  });

  testWidgets('Siguiente completa el paso y actualiza el porcentaje', (tester) async {
    final paths = <String>[];
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson(_textSteps),
      localProgress: LocalLessonProgressRepository(MemoryLessonProgressStore()),
    );
    await tester.ensureVisible(find.text(LearningMessages.next));
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    expect(find.text('Paso 2 de 2'), findsOneWidget);
    expect(find.text('1 de 2 pasos'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text(LearningMessages.lessonCompleted), findsNothing);
  });

  testWidgets('Continuar en ejercicio actualiza el progreso', (tester) async {
    final paths = <String>[];
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson(_exerciseLesson),
      localProgress: LocalLessonProgressRepository(MemoryLessonProgressStore()),
    );
    expect(find.text('0%'), findsOneWidget);
    await tester.tap(find.text('Caballo'));
    await tester.pump();
    await tester.tap(find.text(LearningMessages.exerciseSubmit));
    await tester.pumpAndSettle();
    expect(find.text('0%'), findsOneWidget);
    expect(find.text('Siguiente contenido'), findsNothing);
    await tester.tap(find.text(LearningMessages.exerciseContinue));
    await tester.pumpAndSettle();
    expect(find.text('Siguiente contenido'), findsOneWidget);
    expect(find.text('1 de 2 pasos'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(paths.any((path) => path.contains('/api/ai')), isFalse);
  });

  testWidgets('salir y volver recupera el progreso', (tester) async {
    final store = MemoryLessonProgressStore();
    final repo = LocalLessonProgressRepository(store);
    final paths = <String>[];
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson(_textSteps),
      localProgress: repo,
    );
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    expect(find.text('Paso 2 de 2'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();

    final reopen = <String>[];
    await pumpLesson(
      tester,
      paths: reopen,
      lesson: _lessonJson(_textSteps),
      localProgress: LocalLessonProgressRepository(store),
    );
    expect(find.text('Paso 2 de 2'), findsOneWidget);
    expect(find.text('1 de 2 pasos'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('El objetivo'), findsWidgets);
  });

  testWidgets('lección completada muestra mensaje y 100%', (tester) async {
    final paths = <String>[];
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson(_textSteps),
      localProgress: LocalLessonProgressRepository(MemoryLessonProgressStore()),
    );
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(LearningMessages.finish));
    await tester.tap(find.text(LearningMessages.finish));
    await tester.pumpAndSettle();
    expect(find.text(LearningMessages.lessonCompleted), findsOneWidget);
    expect(find.text(LearningMessages.lessonCompletedBody), findsOneWidget);
    expect(find.text(LearningMessages.lessonCompletedPraise), findsOneWidget);
    expect(find.text(LearningMessages.backToLessons), findsOneWidget);
    expect(find.text('2 de 2 pasos'), findsWidgets);
    expect(find.text('100%'), findsWidgets);
    expect(
      find.bySemanticsLabel(RegExp('Lección completada')),
      findsWidgets,
    );
  });

  testWidgets('invitado guarda local sin backend ni Gemini', (tester) async {
    final paths = <String>[];
    final before = await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson(_textSteps),
      localProgress: LocalLessonProgressRepository(MemoryLessonProgressStore()),
    );
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    expect(paths.length, before);
    expect(paths.any((path) => path.contains('/progress')), isFalse);
    expect(paths.any((path) => path.contains('/api/ai')), isFalse);
    expect(find.text('50%'), findsOneWidget);
  });

  testWidgets('autenticado actualiza progreso local y no llama a Gemini', (tester) async {
    final paths = <String>[];
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson(_textSteps),
      localProgress: LocalLessonProgressRepository(MemoryLessonProgressStore()),
      status: AuthStatus.authenticated,
    );
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    expect(find.text('50%'), findsOneWidget);
    expect(paths.any((path) => path.contains('/api/ai')), isFalse);
    expect(paths.any((path) => path.contains('/attempt')), isFalse);
  });

  testWidgets('alto contraste y texto grande muestran el progreso', (tester) async {
    final paths = <String>[];
    final a11y = AccessibilityController(
      const AccessibilitySettings(
        voiceEnabled: false,
        contrast: ContrastMode.high,
        textScale: TextScaleOption.veryLarge,
      ),
    );
    addTearDown(a11y.dispose);
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson(_textSteps),
      localProgress: LocalLessonProgressRepository(MemoryLessonProgressStore()),
      a11y: a11y,
    );
    final context = tester.element(find.byType(LessonScreen));
    expect(context.palette, AppPalette.highContrast);
    expect(MediaQuery.of(context).textScaler.scale(10), closeTo(14.5, 0.01));
    expect(find.text(LearningMessages.progressTitle), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
  });

  testWidgets('sincronización fallida no borra el progreso ni bloquea', (tester) async {
    final paths = <String>[];
    final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson(_textSteps),
      localProgress: repo,
      status: AuthStatus.authenticated,
      failOn: (request) {
        if (request.url.path.contains('/progress') ||
            request.url.path.endsWith('/start')) {
          return Exception('socket');
        }
        return null;
      },
    );
    expect(find.text('Qué es el ajedrez'), findsWidgets);
    expect(find.text('0%'), findsOneWidget);
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    expect(find.text('Paso 2 de 2'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text(LearningMessages.syncOffline), findsOneWidget);
    expect(paths.any((path) => path.contains('/api/ai')), isFalse);
    final stored = await repo.load(ownerId: 'user:session', lessonId: 'l1');
    expect(stored, isNotNull);
    expect(stored!.completedCount, 1);
  });
}
